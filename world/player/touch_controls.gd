class_name TouchControls
extends Control
## Tab S9 landscape touch layout (icons only, no reading needed):
##   left side   floating thumbstick that appears wherever the thumb lands
##   right side  drag to orbit the camera, pinch to zoom, double-tap to swing
##               the camera back behind her
##   bottom right  big paw = Jump, small cat face = Meow, and above them the
##                 action button, which only appears (with the activity's
##                 icon) when there is something to do nearby
##   top right     mute, and the hanger (the wardrobe, any time)
## With a mouse (desktop testing) the same layout works by clicking, holding
## the right button orbits the camera anywhere, and the scroll wheel zooms.

enum Role { NONE, STICK, CAMERA, JUMP, MEOW, ACTION, MUTE, WARDROBE, EMOTE }

const STICK_RADIUS := 110.0
const JUMP_RADIUS := 92.0
const MEOW_RADIUS := 54.0
const ACTION_RADIUS := 72.0
const MUTE_RADIUS := 36.0
const WARDROBE_RADIUS := 40.0
const EMOTE_RADIUS := 40.0
const DOUBLE_TAP := 0.35
const I := Interactable.Icon

var move := Vector2.ZERO
var jump_held := false
## Interactable.Icon to show on the action button, or -1 to hide it.
var action_icon := -1
## Screen area owned by a menu (the wardrobe): touches there are ignored here.
var block_rect := Rect2()

var _touches: Dictionary = {}   # index -> {role, start, pos}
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
var _recenter := false
var _rmb := false
var _last_cam_tap := -10.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Mouse always works (touch laptops, DeX); touches' emulated mouse events
	# are skipped in _input instead.
	_use_mouse = true


func jump_center() -> Vector2:
	return size - Vector2(70.0 + JUMP_RADIUS, 70.0 + JUMP_RADIUS)


func meow_center() -> Vector2:
	return jump_center() + Vector2(-JUMP_RADIUS - MEOW_RADIUS - 30.0, -JUMP_RADIUS * 0.35)


func consume_look() -> Vector2:
	var l := _look
	_look = Vector2.ZERO
	return l


func consume_zoom() -> float:
	var z := _zoom
	_zoom = 1.0
	return z


func action_center() -> Vector2:
	return jump_center() + Vector2(-26.0, -JUMP_RADIUS - ACTION_RADIUS - 34.0)


func mute_center() -> Vector2:
	return Vector2(size.x - 64.0, 64.0)


func wardrobe_center() -> Vector2:
	return mute_center() + Vector2(-MUTE_RADIUS - WARDROBE_RADIUS - 30.0, 0.0)


func emote_center() -> Vector2:
	return wardrobe_center() + Vector2(-WARDROBE_RADIUS - EMOTE_RADIUS - 26.0, 0.0)


func consume_wardrobe() -> bool:
	var w := _wardrobe
	_wardrobe = false
	return w


func consume_emote() -> bool:
	var e := _emote
	_emote = false
	return e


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


func _role_at(p: Vector2) -> Role:
	if block_rect.has_area() and block_rect.has_point(p):
		return Role.NONE
	if action_icon >= 0 and p.distance_to(action_center()) < ACTION_RADIUS * 1.2:
		return Role.ACTION
	if p.distance_to(mute_center()) < MUTE_RADIUS * 1.5:
		return Role.MUTE
	if p.distance_to(wardrobe_center()) < WARDROBE_RADIUS * 1.3:
		return Role.WARDROBE
	if p.distance_to(emote_center()) < EMOTE_RADIUS * 1.3:
		return Role.EMOTE
	if p.distance_to(jump_center()) < JUMP_RADIUS * 1.25:
		return Role.JUMP
	if p.distance_to(meow_center()) < MEOW_RADIUS * 1.3:
		return Role.MEOW
	if p.x < size.x * 0.45:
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
			# Right-drag orbits the camera from anywhere (like most PC games).
			_rmb = event.pressed
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			if not (block_rect.has_area() and block_rect.has_point(event.position)):
				_zoom *= 0.9
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			if not (block_rect.has_area() and block_rect.has_point(event.position)):
				_zoom *= 1.1
	elif _use_mouse and event is InputEventMouseMotion and _rmb:
		if not (block_rect.has_area() and block_rect.has_point(event.position)):
			_look += event.relative
	elif _use_mouse and event is InputEventMouseMotion and _touches.has(100):
		_drag(100, event.position, event.relative)


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	if pressed:
		var role := _role_at(pos)
		_touches[index] = {"role": role, "start": pos, "pos": pos}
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
			Role.WARDROBE:
				_wardrobe = true
			Role.EMOTE:
				_emote = true
	else:
		if _touches.has(index):
			var role: Role = _touches[index].role
			var t: Dictionary = _touches[index]
			if role == Role.CAMERA and (t.pos as Vector2).distance_to(t.start) < 24.0:
				# A tap (not a drag) on the camera side: two quick ones recenter.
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
				# Let the stick follow the thumb so it never runs out of room.
				_stick_center += d - d.normalized() * STICK_RADIUS
				d = pos - _stick_center
			move = d / STICK_RADIUS
			if move.length() < 0.12:
				move = Vector2.ZERO
		Role.CAMERA:
			var cams := _positions(Role.CAMERA)
			if cams.size() >= 2:
				var dist := cams[0].distance_to(cams[1])
				if _pinch_last > 0.0:
					_zoom *= _pinch_last / maxf(dist, 1.0)
				_pinch_last = dist
			else:
				_look += rel
	queue_redraw()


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
# Drawing
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	_action_flash = maxf(0.0, _action_flash - delta * 4.0)
	queue_redraw()


func _draw() -> void:
	var white := Color(1, 1, 1, 0.85)
	var soft := Color(1, 1, 1, 0.22)
	if _count_role(Role.STICK) > 0:
		draw_circle(_stick_center, STICK_RADIUS, soft)
		draw_arc(_stick_center, STICK_RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.5), 3.0, true)
		draw_circle(_stick_center + move * STICK_RADIUS, 46.0, white)
	else:
		# A faint hint of where the stick lives.
		var hint := Vector2(200.0, size.y - 200.0)
		draw_arc(hint, STICK_RADIUS * 0.7, 0, TAU, 40, Color(1, 1, 1, 0.18), 3.0, true)
		draw_circle(hint, 30.0, Color(1, 1, 1, 0.18))

	var jc := jump_center()
	var pressed := jump_held
	draw_circle(jc, JUMP_RADIUS, Color(1.0, 0.62, 0.7, 0.75 if pressed else 0.55))
	draw_arc(jc, JUMP_RADIUS, 0, TAU, 48, white, 4.0, true)
	_draw_paw(jc + Vector2(0, 6), 1.0 if not pressed else 0.9)

	var mc := meow_center()
	draw_circle(mc, MEOW_RADIUS, Color(0.6, 0.75, 1.0, 0.5))
	draw_arc(mc, MEOW_RADIUS, 0, TAU, 40, white, 3.0, true)
	_draw_cat_face(mc)

	if action_icon >= 0:
		var ac := action_center()
		var t := Time.get_ticks_msec() * 0.001
		var r := ACTION_RADIUS * (1.0 + 0.04 * sin(t * 5.0) - 0.08 * _action_flash)
		draw_circle(ac, r + 8.0, Color(1, 1, 1, 0.18 + 0.1 * sin(t * 5.0)))
		draw_circle(ac, r, Color(1.0, 0.78, 0.3, 0.8))
		draw_arc(ac, r, 0, TAU, 48, white, 4.0, true)
		draw_icon(action_icon, ac, r / 72.0)

	var muted := Game.has_flag("muted")
	var uc := mute_center()
	draw_circle(uc, MUTE_RADIUS, Color(0.3, 0.3, 0.45, 0.35))
	draw_arc(uc, MUTE_RADIUS, 0, TAU, 32, Color(1, 1, 1, 0.6), 2.5, true)
	_draw_speaker(uc, muted)

	var wc := wardrobe_center()
	draw_circle(wc, WARDROBE_RADIUS, Color(1.0, 0.62, 0.78, 0.5))
	draw_arc(wc, WARDROBE_RADIUS, 0, TAU, 32, Color(1, 1, 1, 0.7), 2.5, true)
	draw_icon(I.HANGER, wc + Vector2(0, 4), 0.62)

	var ec := emote_center()
	draw_circle(ec, EMOTE_RADIUS, Color(0.68, 0.56, 1.0, 0.52))
	draw_arc(ec, EMOTE_RADIUS, 0, TAU, 32, Color(1, 1, 1, 0.7), 2.5, true)
	_star(ec, 20.0, Color(1, 1, 1, 0.95))


func _draw_paw(c: Vector2, s: float) -> void:
	var w := Color(1, 1, 1, 0.95)
	draw_circle(c + Vector2(0, 14) * s, 26.0 * s, w)
	for i in 4:
		var a := lerpf(-2.45, -0.69, float(i) / 3.0)
		var r := 40.0 if i == 0 or i == 3 else 44.0
		draw_circle(c + Vector2(cos(a), sin(a)) * r * s + Vector2(0, 10) * s, 12.0 * s, w)


func _draw_cat_face(c: Vector2) -> void:
	var w := Color(1, 1, 1, 0.95)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-26, -8), c + Vector2(-20, -32), c + Vector2(-6, -18)]), w)
	draw_colored_polygon(PackedVector2Array([c + Vector2(26, -8), c + Vector2(20, -32), c + Vector2(6, -18)]), w)
	draw_circle(c + Vector2(0, 2), 25.0, w)
	var ink := Color(0.35, 0.4, 0.6)
	draw_circle(c + Vector2(-9, -2), 3.5, ink)
	draw_circle(c + Vector2(9, -2), 3.5, ink)
	draw_arc(c + Vector2(-5, 8), 5.0, 0.2, PI - 0.2, 8, ink, 2.0)
	draw_arc(c + Vector2(5, 8), 5.0, 0.2, PI - 0.2, 8, ink, 2.0)


func _draw_speaker(c: Vector2, muted: bool) -> void:
	var w := Color(1, 1, 1, 0.9)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-16, -7), c + Vector2(-7, -7), c + Vector2(3, -16),
		c + Vector2(3, 16), c + Vector2(-7, 7), c + Vector2(-16, 7)]), w)
	if muted:
		draw_line(c + Vector2(8, -8), c + Vector2(20, 8), Color(1, 0.5, 0.5), 4.0, true)
		draw_line(c + Vector2(8, 8), c + Vector2(20, -8), Color(1, 0.5, 0.5), 4.0, true)
	else:
		draw_arc(c + Vector2(4, 0), 9.0, -0.9, 0.9, 8, w, 3.0, true)
		draw_arc(c + Vector2(4, 0), 16.0, -0.9, 0.9, 10, w, 3.0, true)


## Big friendly white icons for the action button (scale 1 = 72 px radius).
func draw_icon(icon: int, c: Vector2, s: float) -> void:
	var w := Color(1, 1, 1, 0.97)
	var gold := Color(1.0, 0.78, 0.3)
	match icon:
		I.SWING:
			draw_line(_p(c, s, -34, -30), _p(c, s, 34, -30), w, 7.0 * s, true)
			draw_line(_p(c, s, -16, -30), _p(c, s, -10, 18), w, 4.0 * s, true)
			draw_line(_p(c, s, 16, -30), _p(c, s, 10, 18), w, 4.0 * s, true)
			draw_rect(Rect2(_p(c, s, -20, 16), Vector2(40, 9) * s), w)
			draw_circle(_p(c, s, 0, 4), 9.0 * s, w)
		I.SLIDE:
			draw_line(_p(c, s, -30, 32), _p(c, s, -30, -30), w, 5.0 * s, true)
			draw_line(_p(c, s, -14, 32), _p(c, s, -14, -30), w, 5.0 * s, true)
			for k in 4:
				draw_line(_p(c, s, -30, -18 + k * 14), _p(c, s, -14, -18 + k * 14), w, 4.0 * s, true)
			var pts := PackedVector2Array()
			for k in 12:
				var u := k / 11.0
				pts.append(_p(c, s, -14 + u * 48, -30 + 58 * (u * u * (3.0 - 2.0 * u))))
			draw_polyline(pts, w, 8.0 * s, true)
		I.SLEEP:
			draw_circle(_p(c, s, -6, 4), 26.0 * s, w)
			draw_circle(_p(c, s, 6, -6), 23.0 * s, gold)
			_z(_p(c, s, 18, -26), 9.0 * s, w)
			_z(_p(c, s, 30, -6), 6.0 * s, w)
		I.SIT:
			_cat_sit(c, s, w)
		I.EAT:
			draw_colored_polygon(_ellipse(_p(c, s, 0, 14), 34.0 * s, 16.0 * s, 0.0, PI), w)
			draw_rect(Rect2(_p(c, s, -34, 12), Vector2(68, 5) * s), w)
			_fish(_p(c, s, 0, -14), s * 0.8, w)
		I.MIRROR:
			draw_colored_polygon(_ellipse(c, 24.0 * s, 32.0 * s), w)
			draw_colored_polygon(_ellipse(c, 17.0 * s, 25.0 * s), Color(0.65, 0.85, 1.0))
			_star(_p(c, s, 22, -24), 11.0 * s, w)
		I.SPIN:
			draw_arc(c, 26.0 * s, 0.3, TAU - 0.6, 24, w, 8.0 * s, true)
			var tip := c + Vector2(cos(0.3), sin(0.3)) * 26.0 * s
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-14, -4) * s, tip + Vector2(10, -6) * s, tip + Vector2(0, 14) * s]), w)
		I.CANNON:
			draw_set_transform(c + Vector2(4, -4) * s, -0.6)
			draw_rect(Rect2(Vector2(-30, -11) * s, Vector2(56, 22) * s), w)
			draw_circle(Vector2(26, 0) * s, 13.0 * s, w)
			draw_set_transform(Vector2.ZERO, 0.0)
			draw_circle(_p(c, s, -8, 20), 15.0 * s, w)
			draw_circle(_p(c, s, -8, 20), 6.0 * s, gold)
		I.MUSIC:
			draw_circle(_p(c, s, -12, 20), 12.0 * s, w)
			draw_line(_p(c, s, -1, 20), _p(c, s, -1, -28), w, 6.0 * s, true)
			draw_line(_p(c, s, -1, -28), _p(c, s, 20, -16), w, 8.0 * s, true)
		I.WAKE:
			draw_circle(c, 18.0 * s, w)
			for k in 8:
				var a := TAU * k / 8.0
				draw_line(c + Vector2(cos(a), sin(a)) * 26.0 * s, c + Vector2(cos(a), sin(a)) * 36.0 * s, w, 5.0 * s, true)
		I.BALL:
			draw_circle(c, 28.0 * s, w)
			draw_arc(c + Vector2(-34, 0) * s, 34.0 * s, -0.75, 0.75, 12, Color(1.0, 0.45, 0.5), 6.0 * s, true)
			draw_arc(c + Vector2(34, 0) * s, 34.0 * s, PI - 0.75, PI + 0.75, 12, Color(0.4, 0.6, 1.0), 6.0 * s, true)
		I.PUSH:
			for k in 2:
				var y := 6.0 - k * 22.0
				draw_polyline(PackedVector2Array([_p(c, s, -22, y + 12), _p(c, s, 0, y - 8), _p(c, s, 22, y + 12)]), w, 9.0 * s, true)
		I.GIFT:
			draw_rect(Rect2(_p(c, s, -26, -6), Vector2(52, 36) * s), w)
			draw_rect(Rect2(_p(c, s, -30, -18), Vector2(60, 14) * s), w)
			draw_rect(Rect2(_p(c, s, -5, -18), Vector2(10, 48) * s), gold)
			for sx: float in [-1.0, 1.0]:
				draw_circle(_p(c, s, sx * 11, -26), 10.0 * s, w)
		I.HANGER:
			draw_arc(_p(c, s, 0, -22), 8.0 * s, PI, TAU + 1.2, 10, w, 5.0 * s, true)
			draw_polyline(PackedVector2Array([_p(c, s, 0, -14), _p(c, s, -34, 16), _p(c, s, 34, 16), _p(c, s, 0, -14)]), w, 6.0 * s, true)
		I.HEART:
			draw_circle(_p(c, s, -13, -6), 16.0 * s, w)
			draw_circle(_p(c, s, 13, -6), 16.0 * s, w)
			draw_colored_polygon(PackedVector2Array([_p(c, s, -28, 0), _p(c, s, 28, 0), _p(c, s, 0, 28)]), w)
		I.LEVER:
			draw_rect(Rect2(_p(c, s, -26, 14), Vector2(52, 14) * s), w)
			draw_line(_p(c, s, 0, 18), _p(c, s, 18, -22), w, 7.0 * s, true)
			draw_circle(_p(c, s, 18, -24), 10.0 * s, gold)
		I.BOOK:
			draw_colored_polygon(PackedVector2Array([_p(c, s, -32, -18), _p(c, s, -2, -12), _p(c, s, -2, 24), _p(c, s, -32, 18)]), w)
			draw_colored_polygon(PackedVector2Array([_p(c, s, 32, -18), _p(c, s, 2, -12), _p(c, s, 2, 24), _p(c, s, 32, 18)]), w)
		I.LANTERN:
			# A glowing lantern with an "up" arrow: go back to the lantern.
			draw_circle(_p(c, s, -8, 8), 22.0 * s, Color(1.0, 0.9, 0.55, 0.55))
			draw_rect(Rect2(_p(c, s, -22, -8), Vector2(28, 32) * s), w)
			draw_rect(Rect2(_p(c, s, -16, -2), Vector2(16, 20) * s), gold)
			draw_rect(Rect2(_p(c, s, -25, -14), Vector2(34, 7) * s), w)
			draw_arc(_p(c, s, -8, -16), 8.0 * s, PI, TAU, 8, w, 4.0 * s, true)
			draw_colored_polygon(PackedVector2Array([_p(c, s, 26, -32), _p(c, s, 42, -10), _p(c, s, 10, -10)]), w)
			draw_line(_p(c, s, 26, -12), _p(c, s, 26, 24), w, 8.0 * s, true)
		I.DASH:
			# A paw with speed lines.
			for k in 3:
				draw_line(_p(c, s, -40, -14 + k * 14), _p(c, s, -14, -14 + k * 14), w, 5.0 * s, true)
			_draw_paw(c + Vector2(14, 4) * s, 0.6 * s)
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
	draw_polyline(PackedVector2Array([c + Vector2(-r, -r), c + Vector2(r, -r), c + Vector2(-r, r), c + Vector2(r, r)]), col, maxf(2.0, r * 0.4), true)


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 8:
		var a := TAU * k / 8.0 - PI * 0.5
		pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.4))
	draw_colored_polygon(pts, col)


func _fish(c: Vector2, s: float, col: Color) -> void:
	draw_colored_polygon(_ellipse(c, 22.0 * s, 12.0 * s), col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-16, 0) * s, c + Vector2(-32, -12) * s, c + Vector2(-32, 12) * s]), col)


func _cat_sit(c: Vector2, s: float, col: Color) -> void:
	draw_colored_polygon(_ellipse(c + Vector2(0, 14) * s, 22.0 * s, 20.0 * s), col)
	draw_circle(c + Vector2(0, -14) * s, 15.0 * s, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-14, -18) * s, c + Vector2(-12, -36) * s, c + Vector2(-2, -26) * s]), col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(14, -18) * s, c + Vector2(12, -36) * s, c + Vector2(2, -26) * s]), col)
	draw_arc(c + Vector2(26, 22) * s, 12.0 * s, PI, PI * 1.9, 8, col, 6.0 * s, true)

class_name TitleMenu
extends Control
## The title menu: "Whisker Isles" over Home Meadow and her three saved games side by
## side. A game's card shows its cat, the cat's name and how far it has got; tapping it
## plays that game. An empty card starts a new game there, so a new game never writes
## over another one. The little bin on a card deletes that game, but only after the big
## red button that comes up is held down for a moment (so it can't happen by accident).
## Everything is drawn here. Taps, keys and the pad all work one list of buttons
## (`_targets`), with a focus ring for the keys and the pad, like the Critter Book.

## Play saved game `n` (a new game there if it's empty).
signal picked(n: int)
## Saved game `n` was just deleted.
signal deleted(n: int)

const PAPER := Color(1.0, 0.98, 0.93)
const INK := Color(0.40, 0.22, 0.12)
const RED := Color(0.93, 0.34, 0.38)
## Each game has its own colour, so she knows hers by its place and colour.
const SLOT_COLS := [Color(0.96, 0.48, 0.54), Color(0.24, 0.70, 0.96), Color(0.62, 0.48, 0.96)]
## Hold the red button this long to delete a game.
const HOLD_TIME := 1.4

var _infos: Array[Dictionary] = []
var _looks: Array[String] = []
var _targets: Array[Dictionary] = []
var _focus := 0
var _show_focus := false
var _asking := 0          # the game whose delete is being asked about (0 = none)
var _hold := 0.0          # 0..1, how far the red button has been held
var _touch_hold := false
var _key_hold := false
var _press := -1          # the button a tap started on
var _t := 0.0
var _ask_t := 0.0
var _nav_cd := 0.0
var _wiggle := 0.0
var _cover := 0.0         # the cream cover while a game loads
var _covering := false
var _on_covered: Callable
var _ring: StyleBoxFlat


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ring = StyleBoxFlat.new()
	_ring.draw_center = false
	_ring.border_color = UiTheme.GOLD
	_ring.set_border_width_all(7)
	_ring.set_corner_radius_all(38)
	_ring.anti_aliasing = true
	_show_focus = Game.gamepad_mode
	refresh()
	_fit()
	_focus = _default_focus()
	get_viewport().size_changed.connect(_fit)
	Game.input_mode_changed.connect(_on_input_mode_changed)


func _exit_tree() -> void:
	if is_inside_tree() and get_viewport() and get_viewport().size_changed.is_connected(_fit):
		get_viewport().size_changed.disconnect(_fit)
	if is_instance_valid(Game) and Game.input_mode_changed.is_connected(_on_input_mode_changed):
		Game.input_mode_changed.disconnect(_on_input_mode_changed)


## Reads the three saved games again.
func refresh() -> void:
	_infos.clear()
	_looks.clear()
	for n in range(1, Game.SLOTS + 1):
		var info := Game.slot_info(n)
		_infos.append(info)
		_looks.append(UiStage.cat_look(info.look) if not info.is_empty() else "")
	if is_inside_tree():
		_layout()


## Covers the screen (a game is loading), then calls `done` once that has been drawn.
func cover_then(done: Callable) -> void:
	_covering = true
	_on_covered = done
	mouse_filter = Control.MOUSE_FILTER_STOP


func asking() -> int:
	return _asking


## The buttons there are now, for tests: [{do, r, arg}].
func targets() -> Array[Dictionary]:
	return _targets


func _on_input_mode_changed(is_gamepad: bool) -> void:
	_show_focus = is_gamepad


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	_layout()


# ---------------------------------------------------------------------------
# Layout
# ---------------------------------------------------------------------------

func _cards() -> Array[Rect2]:
	var gap := clampf(size.x * 0.03, 22.0, 48.0)
	var w := clampf((size.x - 120.0 - gap * 2.0) / 3.0, 250.0, 380.0)
	var h := clampf(size.y * 0.52, 380.0, 480.0)
	var x0 := (size.x - w * 3.0 - gap * 2.0) * 0.5
	var y := size.y - h - clampf(size.y * 0.05, 24.0, 54.0)
	var out: Array[Rect2] = []
	for i in Game.SLOTS:
		out.append(Rect2(Vector2(x0 + float(i) * (w + gap), y), Vector2(w, h)))
	return out


func _circle(c: Vector2, r: float) -> Rect2:
	return Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)


func _bin_center(r: Rect2) -> Vector2:
	return Vector2(r.end.x - 36.0, r.position.y + 36.0)


func _hold_center(r: Rect2) -> Vector2:
	return Vector2(r.get_center().x, r.end.y - 132.0)


func _add(what: String, r: Rect2, n: int) -> void:
	_targets.append({"do": what, "r": r, "arg": n})


func _layout() -> void:
	_targets.clear()
	var cards := _cards()
	for i in cards.size():
		var n := i + 1
		var r: Rect2 = cards[i]
		if _asking == n:
			# (The whole card says "keep it"; the red button on it deletes.)
			_add("keep", r, n)
			_add("hold", _circle(_hold_center(r), 62.0), n)
			_add("keep", _circle(_bin_center(r), 30.0), n)
		elif _infos[i].is_empty():
			_add("new", r, n)
		else:
			_add("play", r, n)
			_add("bin", _circle(_bin_center(r), 30.0), n)
	_focus = clampi(_focus, 0, maxi(0, _targets.size() - 1))
	queue_redraw()


func _find(what: String, n: int) -> int:
	for i in _targets.size():
		if _targets[i].do == what and int(_targets[i].arg) == n:
			return i
	return -1


## The game played last; else the first one.
func _default_focus() -> int:
	var i := _find("play", Game.slot)
	if i >= 0:
		return i
	for j in _targets.size():
		if _targets[j].do in ["play", "new"]:
			return j
	return 0


# ---------------------------------------------------------------------------
# Doing things
# ---------------------------------------------------------------------------

func _activate(i: int) -> void:
	if i < 0 or i >= _targets.size() or _covering:
		return
	var t: Dictionary = _targets[i]
	var n := int(t.arg)
	match str(t.do):
		"play", "new":
			Sfx.play("click")
			picked.emit(n)
		"bin":
			Sfx.play("pop", null, 1.2, -4.0)
			_asking = n
			_ask_t = 0.0
			_hold = 0.0
			_layout()
			# (The pad's focus goes to the little x, not the red button.)
			for j in range(_targets.size() - 1, -1, -1):
				if _targets[j].do == "keep" and int(_targets[j].arg) == n:
					_focus = j
					break
		"keep":
			Sfx.play("click")
			_asking = 0
			_hold = 0.0
			_layout()
			_focus = maxi(0, _find("play", n))
		"hold":
			# A tap isn't enough: it wiggles to say "hold me".
			_wiggle = 0.45


func _delete_now() -> void:
	var n := _asking
	_asking = 0
	_hold = 0.0
	_touch_hold = false
	_key_hold = false
	Game.delete_slot(n)
	Sfx.play("pop", null, 0.8, -2.0)
	refresh()
	_focus = maxi(0, _find("new", n))
	deleted.emit(n)


func _move(dir: Vector2) -> void:
	_show_focus = true
	# (The arrow keys and WASD also work the stick: no second step for the same press.)
	_nav_cd = maxf(_nav_cd, 0.3)
	if _targets.is_empty():
		return
	var from: Vector2 = (_targets[clampi(_focus, 0, _targets.size() - 1)].r as Rect2).get_center()
	var best := -1
	var best_score := INF
	for i in _targets.size():
		if i == _focus:
			continue
		var d: Vector2 = (_targets[i].r as Rect2).get_center() - from
		if d.length() < 2.0 or d.normalized().dot(dir) < 0.3:
			continue
		var score := d.dot(dir) + absf(d.cross(dir)) * 2.4
		if score < best_score:
			best_score = score
			best = i
	if best >= 0:
		_focus = best
		Sfx.play("click", null, 1.4, -6.0)


func _hit(pos: Vector2) -> int:
	# Small buttons sit on top of their cards: they're tried first.
	for i in range(_targets.size() - 1, -1, -1):
		var r: Rect2 = _targets[i].r
		if _targets[i].do in ["bin", "hold", "keep"] and r.size.x < 200.0:
			if pos.distance_to(r.get_center()) <= r.size.x * 0.5 + 8.0:
				return i
		elif r.has_point(pos):
			return i
	return -1


func _process(delta: float) -> void:
	_t += delta
	_ask_t += delta
	_nav_cd = maxf(0.0, _nav_cd - delta)
	_wiggle = maxf(0.0, _wiggle - delta)
	if _covering:
		_cover = minf(1.0, _cover + delta / 0.25)
		if _cover >= 1.0 and _on_covered.is_valid():
			# (One more frame, so the cover is on screen before the load stalls it.)
			var done := _on_covered
			_on_covered = Callable()
			get_tree().process_frame.connect(done, CONNECT_ONE_SHOT)
	if _asking > 0:
		var on_hold: bool = _focus >= 0 and _focus < _targets.size() and _targets[_focus].do == "hold"
		if _touch_hold or (_key_hold and on_hold):
			_hold = minf(1.0, _hold + delta / HOLD_TIME)
			if _hold >= 1.0:
				_delete_now()
		else:
			_hold = maxf(0.0, _hold - delta * 2.5)
	var sv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if sv.length() > 0.55 and _nav_cd <= 0.0 and not _covering:
		var d := Vector2.RIGHT if absf(sv.x) > absf(sv.y) and sv.x > 0.0 else (Vector2.LEFT if absf(sv.x) > absf(sv.y) else (Vector2.DOWN if sv.y > 0.0 else Vector2.UP))
		_move(d)
		_nav_cd = 0.24
	elif sv.length() < 0.25:
		_nav_cd = minf(_nav_cd, 0.04)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if _covering:
		return
	var vp := get_viewport()
	if event is InputEventJoypadButton:
		if event.button_index == JOY_BUTTON_A and not event.pressed:
			_key_hold = false
			return
		if not event.pressed:
			return
		_show_focus = true
		match event.button_index:
			JOY_BUTTON_A, JOY_BUTTON_START:
				_press_focus()
			JOY_BUTTON_B:
				if _asking > 0:
					_activate(_find("keep", _asking))
			JOY_BUTTON_X, JOY_BUTTON_Y:
				_ask_focused()
			JOY_BUTTON_DPAD_UP:
				_move(Vector2.UP)
			JOY_BUTTON_DPAD_DOWN:
				_move(Vector2.DOWN)
			JOY_BUTTON_DPAD_LEFT:
				_move(Vector2.LEFT)
			JOY_BUTTON_DPAD_RIGHT:
				_move(Vector2.RIGHT)
			_:
				return
		vp.set_input_as_handled()
	elif event is InputEventKey:
		if event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not event.pressed:
			_key_hold = false
			return
		if not event.pressed or event.echo:
			return
		match event.physical_keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_show_focus = true
				_press_focus()
			KEY_ESCAPE, KEY_BACKSPACE:
				if _asking > 0:
					_activate(_find("keep", _asking))
			KEY_DELETE, KEY_X:
				_ask_focused()
			KEY_LEFT, KEY_A:
				_move(Vector2.LEFT)
			KEY_RIGHT, KEY_D:
				_move(Vector2.RIGHT)
			KEY_UP, KEY_W:
				_move(Vector2.UP)
			KEY_DOWN, KEY_S:
				_move(Vector2.DOWN)
			_:
				return
		vp.set_input_as_handled()


## A (or Enter) on the focused button: the red one fills while it's held.
func _press_focus() -> void:
	if _focus >= 0 and _focus < _targets.size() and _targets[_focus].do == "hold":
		_key_hold = true
	else:
		_activate(_focus)


## X (or Delete) on a game's card asks to delete it.
func _ask_focused() -> void:
	if _asking > 0 or _focus < 0 or _focus >= _targets.size():
		return
	if _targets[_focus].do == "play":
		_activate(_find("bin", int(_targets[_focus].arg)))


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if _covering:
		accept_event()
		return
	var down := Vector2.INF
	var up := Vector2.INF
	if event is InputEventScreenTouch:
		if event.pressed:
			down = event.position
		else:
			up = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			down = event.position
		else:
			up = event.position
	if down != Vector2.INF:
		accept_event()
		_show_focus = false
		_press = _hit(down)
		if _press >= 0 and _targets[_press].do == "hold":
			_focus = _press
			_touch_hold = true
		return
	if up == Vector2.INF:
		return
	accept_event()
	var was_holding := _touch_hold
	_touch_hold = false
	var i := _hit(up)
	if i >= 0 and i == _press and not was_holding:
		_focus = i
		_activate(i)
	elif was_holding and _hold < 1.0:
		_wiggle = 0.45
	_press = -1


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

func _draw() -> void:
	# A soft glow under the cards, so they read over the meadow.
	var top := size.y * 0.38
	draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(size.x, top), size, Vector2(0, size.y)]),
		PackedColorArray([Color(1.0, 0.93, 0.84, 0.0), Color(1.0, 0.93, 0.84, 0.0), Color(1.0, 0.90, 0.80, 0.62), Color(1.0, 0.90, 0.80, 0.62)]))
	_draw_title(Vector2(size.x * 0.5, clampf(size.y * 0.15, 90.0, 150.0) + sin(_t * 1.6) * 4.0))
	var cards := _cards()
	for i in cards.size():
		var appear := UiTheme.ease_out_back(clampf((_t - 0.15 - float(i) * 0.09) / 0.5, 0.0, 1.0))
		var r: Rect2 = cards[i]
		r.position.y += (1.0 - appear) * (size.y - r.position.y + 40.0)
		var n := i + 1
		if _asking == n:
			_draw_asking(n, r)
		elif _infos[i].is_empty():
			_draw_new(n, r)
		else:
			_draw_game(n, r, _infos[i])
	if _show_focus and _focus >= 0 and _focus < _targets.size() and _t > 0.7:
		var fr: Rect2 = _targets[_focus].r
		var is_round := fr.size.x < 200.0
		_ring.set_corner_radius_all(int(fr.size.x * 0.5 + 10.0) if is_round else 40)
		var pulse := 6.0 + sin(_t * 6.0) * 3.0
		draw_style_box(_ring, fr.grow(pulse + (6.0 if is_round else 0.0)))
	if _cover > 0.0:
		_draw_cover()


func _draw_title(c: Vector2) -> void:
	var text := "Whisker Isles"
	var fs := UiTheme.fit_size(text, 96, size.x * 0.8)
	UiTheme.draw_puffy(self, Vector2(0.0, c.y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color(1.0, 0.56, 0.62), Color(0.56, 0.12, 0.34), {"sticker": true})
	var w := UiTheme.font_bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	for s in [-1.0, 1.0]:
		var p := c + Vector2(s * (w * 0.5 + 52.0), -fs * 0.32)
		KidUi.draw_icon(self, "paw", p, 24.0, Color(1.0, 0.56, 0.62))


func _slot_col(n: int) -> Color:
	return SLOT_COLS[(n - 1) % SLOT_COLS.size()]


## One saved game: its cat, its name, its yarn, critters and level, and Play.
func _draw_game(n: int, r: Rect2, info: Dictionary) -> void:
	var col := _slot_col(n)
	var last := n == Game.slot
	if last:
		# The one she played last glows a little.
		UiTheme.draw_story_rect(self, r.grow(8.0 + sin(_t * 3.0) * 2.0), Color(UiTheme.GOLD, 0.35), Color(0, 0, 0, 0), 42, 0.0, {"border_w": 0, "shadow": 0, "sheen": 0.0})
	UiTheme.draw_story_rect(self, r, PAPER, col.lerp(Color.WHITE, 0.15), 36, 8.0, {"border_w": 6, "shadow": 16, "sheen": 0.15})
	# Her cat.
	var side := minf(r.size.x * 0.66, r.size.y * 0.44)
	var pc := Vector2(r.get_center().x, r.position.y + 26.0 + side * 0.5)
	UiTheme.draw_gloss_circle(self, pc, side * 0.5, col.lerp(Color.WHITE, 0.55), Color.WHITE)
	var tex := UiStage.shot(_looks[n - 1])
	if tex:
		var q := side * 0.47
		draw_texture_rect(tex, Rect2(pc - Vector2(q, q * 1.04), Vector2(q, q) * 2.0), false)
	else:
		KidUi.draw_icon(self, "cat", pc, side * 0.28, col.darkened(0.35))
	# Its name.
	var nm := str(info.name)
	var nfs := UiTheme.fit_size(nm, 40, r.size.x - 44.0)
	var ny := pc.y + side * 0.5 + 14.0 + float(nfs)
	UiTheme.draw_puffy(self, Vector2(r.position.x, ny), nm, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, nfs, col.lerp(Color.WHITE, 0.1), col.darkened(0.6), {"sticker": true})
	# How far it has got: Golden Yarn, critters found, level.
	var stats := [["yarn", str(info.yarn)], ["paw", str(info.critters)], ["star", str(info.level)]]
	var gap := 8.0
	var pw := (r.size.x - 40.0 - gap * 2.0) / 3.0
	var py := ny + 16.0
	for k in stats.size():
		var pr := Rect2(Vector2(r.position.x + 20.0 + float(k) * (pw + gap), py), Vector2(pw, 44.0))
		UiTheme.draw_story_rect(self, pr, Color(1.0, 0.94, 0.84), Color.WHITE, 22, 3.0, {"border_w": 2, "shadow": 4})
		var ic := Vector2(pr.position.x + 24.0, pr.get_center().y)
		KidUi.draw_icon(self, stats[k][0], ic, 15.0, UiTheme.GOLD if stats[k][0] != "paw" else Color(0.94, 0.56, 0.30))
		draw_string(UiTheme.font_bold(), Vector2(ic.x + 20.0, pr.get_center().y + 9.0), stats[k][1], HORIZONTAL_ALIGNMENT_LEFT, pw - 48.0, UiTheme.fit_size(stats[k][1], 24, pw - 48.0), INK)
	# Play.
	var bw := r.size.x * 0.62
	var bh := 76.0
	var breath := 1.0 + (sin(_t * 4.0) * 0.03 if last else 0.0)
	var bc := Vector2(r.get_center().x, r.end.y - 22.0 - bh * 0.5)
	var br := Rect2(bc - Vector2(bw, bh) * 0.5 * breath, Vector2(bw, bh) * breath)
	UiTheme.draw_story_rect(self, br, UiTheme.MINT, Color.WHITE, 38, 6.0, {"border_w": 4, "shadow": 8, "sheen": 0.3})
	KidUi.draw_icon(self, "play", bc, 22.0 * breath, Color.WHITE)
	# The bin.
	var bin_c := _bin_center(r)
	UiTheme.draw_gloss_circle(self, bin_c, 24.0, Color(1.0, 0.93, 0.91), Color.WHITE)
	_bin(bin_c, 12.0, RED.darkened(0.15))


## An empty space: a new game goes here.
func _draw_new(n: int, r: Rect2) -> void:
	var col := _slot_col(n)
	UiTheme.draw_story_rect(self, r, Color(1.0, 0.97, 0.92, 0.74), Color(1.0, 1.0, 1.0, 0.9), 36, 4.0, {"border_w": 4, "shadow": 8, "stitch": Color(col, 0.7), "stitch_inset": 16.0})
	var c := Vector2(r.get_center().x, r.position.y + r.size.y * 0.42)
	var rad := minf(r.size.x * 0.24, 76.0) * (1.0 + sin(_t * 3.2 + float(n)) * 0.03)
	UiTheme.draw_gloss_circle(self, c, rad, col, Color.WHITE)
	var arm := rad * 0.5
	var thick := rad * 0.2
	draw_rect(Rect2(c - Vector2(arm, thick * 0.5), Vector2(arm * 2.0, thick)), Color.WHITE)
	draw_rect(Rect2(c - Vector2(thick * 0.5, arm), Vector2(thick, arm * 2.0)), Color.WHITE)
	var text := "New Game"
	var fs := UiTheme.fit_size(text, 40, r.size.x - 40.0)
	UiTheme.draw_puffy(self, Vector2(r.position.x, c.y + rad + 30.0 + float(fs) * 0.8), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, Color.WHITE, col.darkened(0.45), {"sticker": true})


## "Delete this game?": its cat, greyed, and a red button to hold down.
func _draw_asking(n: int, r: Rect2) -> void:
	var info: Dictionary = _infos[n - 1]
	var shake := sin(_wiggle * 60.0) * 6.0 * _wiggle / 0.45
	UiTheme.draw_story_rect(self, r, Color(1.0, 0.93, 0.92), RED.lerp(Color.WHITE, 0.35), 36, 8.0, {"border_w": 6, "shadow": 16})
	var side := minf(r.size.x * 0.42, r.size.y * 0.3)
	var pc := Vector2(r.get_center().x, r.position.y + 30.0 + side * 0.5)
	UiTheme.draw_gloss_circle(self, pc, side * 0.5, Color(0.86, 0.84, 0.86), Color.WHITE)
	var tex := UiStage.shot(_looks[n - 1])
	if tex:
		var q := side * 0.47
		draw_texture_rect(tex, Rect2(pc - Vector2(q, q * 1.04), Vector2(q, q) * 2.0), false, Color(0.75, 0.75, 0.8, 0.85))
	var nm := str(info.get("name", ""))
	var title := "Delete %s?" % nm if nm != "" else "Delete?"
	var fs := UiTheme.fit_size(title, 34, r.size.x - 40.0)
	UiTheme.draw_puffy(self, Vector2(r.position.x, pc.y + side * 0.5 + 18.0 + float(fs)), title, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, RED.lerp(Color.WHITE, 0.25), RED.darkened(0.55), {"sticker": true})
	# The red button, and how far it's been held.
	var hc := _hold_center(r) + Vector2(shake, 0.0)
	var pressed := _touch_hold or _key_hold
	UiTheme.draw_gloss_circle(self, hc, 56.0, RED, Color.WHITE, pressed)
	_bin(hc, 24.0, Color.WHITE)
	draw_arc(hc, 66.0, 0.0, TAU, 48, Color(RED, 0.18), 9.0, true)
	if _hold > 0.0:
		draw_arc(hc, 66.0, -PI * 0.5, -PI * 0.5 + TAU * _hold, 48, UiTheme.GOLD, 9.0, true)
	var hint := "Hold to delete"
	draw_string(UiTheme.font_bold(), Vector2(r.position.x, hc.y + 94.0), hint, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, UiTheme.fit_size(hint, 22, r.size.x - 30.0), Color(RED.darkened(0.4), 0.9))
	# Keep it.
	var kc := _bin_center(r)
	UiTheme.draw_gloss_circle(self, kc, 26.0, Color.WHITE, Color(1, 1, 1, 0.9))
	KidUi.draw_icon(self, "close", kc, 13.0, INK)


## A little bin: lid, handle and a body with three lines.
func _bin(c: Vector2, s: float, col: Color) -> void:
	var body := PackedVector2Array([c + Vector2(-s * 0.72, -s * 0.42), c + Vector2(s * 0.72, -s * 0.42), c + Vector2(s * 0.56, s * 0.95), c + Vector2(-s * 0.56, s * 0.95)])
	draw_colored_polygon(body, col)
	draw_rect(Rect2(c + Vector2(-s * 0.92, -s * 0.78), Vector2(s * 1.84, s * 0.26)), col)
	draw_rect(Rect2(c + Vector2(-s * 0.3, -s * 1.02), Vector2(s * 0.6, s * 0.3)), col)
	var gap_col := Color(1.0, 1.0, 1.0, 0.55) if col != Color.WHITE else Color(RED, 0.9)
	for k in [-1.0, 0.0, 1.0]:
		draw_line(c + Vector2(k * s * 0.3, -s * 0.18), c + Vector2(k * s * 0.26, s * 0.72), gap_col, maxf(1.5, s * 0.12), true)


## While a game loads: cream, the title and a turning paw.
func _draw_cover() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.95, 0.88, _cover))
	if _cover < 0.6:
		return
	var a := (_cover - 0.6) / 0.4
	var text := "Whisker Isles"
	var fs := UiTheme.fit_size(text, 96, size.x * 0.8)
	UiTheme.draw_puffy(self, Vector2(0.0, size.y * 0.46), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color(1.0, 0.56, 0.62, a), Color(0.56, 0.12, 0.34, a), {"sticker": true})
	for k in 3:
		var p := Vector2(size.x * 0.5 + (float(k) - 1.0) * 56.0, size.y * 0.62 - absf(sin(_t * 5.0 - float(k) * 0.6)) * 14.0)
		KidUi.draw_icon(self, "paw", p, 18.0, Color(1.0, 0.56, 0.62, a))

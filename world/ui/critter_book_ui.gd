class_name CritterBookUI
extends Control
## The Critter Book: the 100 hidden critters of Whisker Isles, how many she has found
## and where the rest are hiding. Three kinds of page:
##   cover    the count, the three kinds and the ten places (tap one to open it)
##   place    a polaroid per critter: its photo once found, a dark shape and
##            picture hints while it's still hiding
##   critter  the live critter on a turntable, its fun fact and its call
## Everything is drawn here. Taps, keys and the pad all work one list of buttons
## (`_targets`), with a focus ring for the keys and the pad.

signal closed

enum Page { COVER, PLACE, CRITTER }

## Green Real, purple Legend, pink Wonder.
const KIND_COLS := [Color(0.40, 0.78, 0.36), Color(0.62, 0.46, 0.96), Color(1.0, 0.50, 0.76)]
const BINDING := Color(0.94, 0.56, 0.30)
const PAPER := Color(1.0, 0.98, 0.93)
const INK := Color(0.40, 0.22, 0.12)
## A hiding critter's shape.
const NIGHT := Color(0.12, 0.16, 0.40)
const CHIP := Color(1.0, 0.98, 0.92)
const SKY_PLACES := ["sky_castle"]

var _page := Page.COVER
var _place := "home_meadow"
var _critter := ""
var _filter := 0          # 0 all, 1 found, 2 still hiding
var _open_t := 0.0
var _open_age := 0.0
var _page_t := 9.0        # seconds since this page came in (the cards stagger in)
var _nav_cd := 0.0
var _targets: Array[Dictionary] = []
var _focus := 0
var _show_focus := false
var _wiggle := 0.0
var _wiggle_i := -1
var _seen := 0            # when she last closed the book: anything found since is NEW!
var _look := 0
var _swipe := Vector2.INF
var _stage: UiStage
var _bg: ColorRect
var _ring: StyleBoxFlat


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_seen = int(Game.flags.get("critter_book_seen", 0))
	if _critter == "" and _page == Page.COVER and CritterCatalog.PLACES.any(func(p: Dictionary) -> bool: return p.id == Game.current_island):
		_place = Game.current_island
	_bg = UiTheme.backdrop(Color(1.0, 0.74, 0.46))
	_bg.show_behind_parent = true
	_bg.modulate.a = 0.0
	add_child(_bg)
	_ring = StyleBoxFlat.new()
	_ring.draw_center = false
	_ring.border_color = UiTheme.GOLD
	_ring.set_border_width_all(6)
	_ring.set_corner_radius_all(26)
	_ring.anti_aliasing = true
	_show_focus = Game.gamepad_mode
	_fit()
	_focus = _default_focus()
	get_viewport().size_changed.connect(_fit)
	Game.input_mode_changed.connect(_on_input_mode_changed)
	Game.critter_found.connect(_on_found)


func _exit_tree() -> void:
	if is_inside_tree() and get_viewport() and get_viewport().size_changed.is_connected(_fit):
		get_viewport().size_changed.disconnect(_fit)
	if is_instance_valid(Game):
		if Game.input_mode_changed.is_connected(_on_input_mode_changed):
			Game.input_mode_changed.disconnect(_on_input_mode_changed)
		if Game.critter_found.is_connected(_on_found):
			Game.critter_found.disconnect(_on_found)


## Opens straight onto a place's page (from the map's paw counters).
func open_at(place: String) -> void:
	if place == "" or CritterCatalog.place_name(place) == place:
		return
	_place = place
	_page = Page.PLACE
	_page_t = 0.0
	if is_inside_tree():
		_layout()
		_focus = _default_focus()


## Opens straight onto one critter's page.
func open_critter(id: String) -> void:
	var c := CritterCatalog.by_id(id)
	if c.is_empty():
		return
	_place = c.place
	_critter = id
	_page = Page.CRITTER
	_page_t = 0.0
	if is_inside_tree():
		_layout()
		_focus = _default_focus()


func page() -> int:
	return _page


func place() -> String:
	return _place


func critter() -> String:
	return _critter


func _on_input_mode_changed(is_gamepad: bool) -> void:
	_show_focus = is_gamepad
	queue_redraw()


func _on_found(_id: String) -> void:
	_layout()


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	_layout()


func card_rect() -> Rect2:
	var w := clampf(size.x * 0.90, 700.0, 1440.0)
	var h := clampf(size.y * 0.92, 520.0, 920.0)
	return Rect2((size - Vector2(w, h)) * 0.5, Vector2(w, h))


func _close_center() -> Vector2:
	var r := card_rect()
	return Vector2(r.end.x - 52.0, r.position.y + 50.0)


func _back_center() -> Vector2:
	var r := card_rect()
	return Vector2(r.position.x + 52.0, r.position.y + 50.0)


# ---------------------------------------------------------------------------
# What's on each page
# ---------------------------------------------------------------------------

func _add(what: String, r: Rect2, arg: Variant = null) -> void:
	_targets.append({"do": what, "r": r, "arg": arg})


func _round(c: Vector2, r: float) -> Rect2:
	return Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)


func _layout() -> void:
	_targets.clear()
	var cr := card_rect()
	_add("close", _round(_close_center(), 34.0))
	if _page != Page.COVER:
		_add("back", _round(_back_center(), 34.0))
	match _page:
		Page.COVER:
			_layout_cover(cr)
		Page.PLACE:
			_layout_place(cr)
		Page.CRITTER:
			_layout_critter(cr)
	_sync_stage(cr)
	_focus = clampi(_focus, 0, maxi(0, _targets.size() - 1))
	queue_redraw()


func _layout_cover(cr: Rect2) -> void:
	var top := cr.position.y + 324.0
	var bottom := cr.end.y - 112.0
	var gap := 16.0
	var tw := (cr.size.x - 84.0 - gap * 4.0) / 5.0
	var th := (bottom - top - gap) * 0.5
	for i in CritterCatalog.PLACES.size():
		var p: Dictionary = CritterCatalog.PLACES[i]
		var r := Rect2(Vector2(cr.position.x + 42.0 + float(i % 5) * (tw + gap), top + floorf(float(i) / 5.0) * (th + gap)), Vector2(tw, th))
		_add("place", r, p.id)
	_layout_filters(Vector2(cr.get_center().x, cr.end.y - 58.0), 40.0, 112.0)


func _layout_filters(center: Vector2, r: float, step: float) -> void:
	for i in 3:
		_add("filter", _round(center + Vector2((float(i) - 1.0) * step, 0.0), r), i)


func _layout_place(cr: Rect2) -> void:
	_layout_filters(Vector2(_close_center().x - 250.0, _close_center().y), 30.0, 74.0)
	var mid := cr.get_center().y + 40.0
	_add("prev", _round(Vector2(cr.position.x + 4.0, mid), 34.0))
	_add("next", _round(Vector2(cr.end.x - 4.0, mid), 34.0))
	var list := _shown(_place)
	var total := CritterCatalog.in_place(_place).size()
	var cols := clampi(ceili(float(total) / 2.0), 3, 6)
	var area := Rect2(cr.position + Vector2(58.0, 112.0), cr.size - Vector2(116.0, 140.0))
	var gap := 18.0
	var cw := (area.size.x - gap * float(cols - 1)) / float(cols)
	var ch := (area.size.y - gap) * 0.5
	cw = minf(cw, ch * 0.80)
	ch = minf(ch, cw * 1.38)
	var x0 := area.get_center().x - (cw * float(cols) + gap * float(cols - 1)) * 0.5
	var y0 := area.get_center().y - (ch * 2.0 + gap) * 0.5
	for i in list.size():
		var r := Rect2(Vector2(x0 + float(i % cols) * (cw + gap), y0 + floorf(float(i) / float(cols)) * (ch + gap)), Vector2(cw, ch))
		_add("critter", r, list[i].id)


func _layout_critter(cr: Rect2) -> void:
	var mid := cr.get_center().y + 40.0
	_add("prev", _round(Vector2(cr.position.x + 4.0, mid), 34.0))
	_add("next", _round(Vector2(cr.end.x - 4.0, mid), 34.0))
	var info := _info_rect(cr)
	_add("speak", _round(Vector2(info.position.x + 46.0, info.end.y - 46.0), 42.0))


func _stage_rect(cr: Rect2) -> Rect2:
	return Rect2(cr.position + Vector2(56.0, 104.0), Vector2(cr.size.x * 0.42, cr.size.y - 136.0))


func _info_rect(cr: Rect2) -> Rect2:
	var st := _stage_rect(cr)
	return Rect2(Vector2(st.end.x + 30.0, st.position.y), Vector2(cr.end.x - 56.0 - st.end.x - 30.0, st.size.y))


## The live critter on the critter page, once she's found it.
func _sync_stage(cr: Rect2) -> void:
	var want := "critter:" + _critter if _page == Page.CRITTER and Game.has_critter(_critter) else ""
	if _stage and is_instance_valid(_stage) and _stage.kind != want:
		_stage.queue_free()
		_stage = null
	if want == "":
		return
	if _stage == null:
		_stage = UiStage.make(want)
		_stage.turn_time = 11.0
		add_child(_stage)
	var st := _stage_rect(cr).grow(-10.0)
	_stage.position = st.position
	_stage.size = st.size


## The critters of a place that the filter lets through.
func _shown(place: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in CritterCatalog.in_place(place):
		var got := Game.has_critter(c.id)
		if _filter == 0 or (_filter == 1 and got) or (_filter == 2 and not got):
			out.append(c)
	return out


func _locked(place: String) -> bool:
	return place in SKY_PLACES and not Game.has_flag("visited_" + place) and Game.yarn < Cannon.SKY_GATE


func _default_focus() -> int:
	var want := ""
	match _page:
		Page.COVER:
			want = _place
		Page.PLACE:
			want = _critter
		Page.CRITTER:
			want = "speak"
	for i in _targets.size():
		var t: Dictionary = _targets[i]
		if (want != "" and t.arg is String and t.arg == want) or t.do == want:
			return i
	for i in _targets.size():
		if _targets[i].do in ["place", "critter", "speak"]:
			return i
	return 0


# ---------------------------------------------------------------------------
# Doing things
# ---------------------------------------------------------------------------

func _go(p: int) -> void:
	_page = p
	_page_t = 0.0
	_layout()
	_focus = _default_focus()
	Sfx.play("swoosh", null, 1.5, -8.0)


func _activate(i: int) -> void:
	if i < 0 or i >= _targets.size():
		return
	var t: Dictionary = _targets[i]
	match t.do:
		"close":
			_close()
		"back":
			_back()
		"place":
			if _locked(t.arg):
				_wiggle = 0.5
				_wiggle_i = i
				Sfx.play("click", null, 0.6)
				return
			_place = t.arg
			_critter = ""
			Sfx.play("click", null, 1.2)
			_go(Page.PLACE)
		"filter":
			_filter = int(t.arg)
			Sfx.play("click", null, 1.1 + 0.1 * _filter)
			_layout()
			_page_t = 0.0
		"critter":
			_critter = t.arg
			Sfx.play("click", null, 1.3)
			_go(Page.CRITTER)
		"prev":
			_flip(-1)
		"next":
			_flip(1)
		"speak":
			_speak()


func _back() -> void:
	match _page:
		Page.COVER:
			_close()
		Page.PLACE:
			Sfx.play("click")
			_go(Page.COVER)
		Page.CRITTER:
			Sfx.play("click")
			_go(Page.PLACE)


func _close() -> void:
	Sfx.play("click")
	Game.flags["critter_book_seen"] = int(Time.get_unix_time_from_system())
	closed.emit()


## The next place (or the next critter of this place) along.
func _flip(step: int) -> void:
	match _page:
		Page.COVER:
			return
		Page.PLACE:
			var ids: Array = CritterCatalog.PLACES.map(func(p: Dictionary) -> String: return p.id)
			var i := ids.find(_place)
			for _k in ids.size():
				i = (i + step + ids.size()) % ids.size()
				if not _locked(ids[i]):
					break
			_place = ids[i]
			_critter = ""
			_go(Page.PLACE)
		Page.CRITTER:
			var list := CritterCatalog.in_place(_place)
			var i := 0
			for k in list.size():
				if list[k].id == _critter:
					i = k
			_critter = list[(i + step + list.size()) % list.size()].id
			_go(Page.CRITTER)


func _cycle_filter() -> void:
	_filter = (_filter + 1) % 3
	Sfx.play("click", null, 1.1 + 0.1 * _filter)
	_layout()
	_page_t = 0.0


## Its call, so she knows what to listen for.
func _speak() -> void:
	if _critter == "":
		return
	var call := CritterSpots.call_of(_critter)
	Sfx.play(str(call[0]), null, float(call[1]))
	_wiggle = 0.4
	_wiggle_i = _find("speak")


func _find(what: String) -> int:
	for i in _targets.size():
		if _targets[i].do == what:
			return i
	return -1


## Moves the focus ring to the nearest button that way.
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
		queue_redraw()


func _process(delta: float) -> void:
	_open_age += delta
	_page_t += delta
	_nav_cd = maxf(0.0, _nav_cd - delta)
	_wiggle = maxf(0.0, _wiggle - delta)
	if _open_t < 1.0:
		_open_t = minf(1.0, _open_t + delta / 0.34)
	_bg.modulate.a = clampf(_open_t * 1.8, 0.0, 1.0)
	if _stage:
		_stage.modulate.a = clampf(_page_t * 4.0 - 0.4, 0.0, 1.0) * clampf(_open_t * 2.0 - 1.0, 0.0, 1.0)
	var sv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if sv.length() > 0.55 and _nav_cd <= 0.0:
		var d := Vector2.RIGHT if absf(sv.x) > absf(sv.y) and sv.x > 0.0 else (Vector2.LEFT if absf(sv.x) > absf(sv.y) else (Vector2.DOWN if sv.y > 0.0 else Vector2.UP))
		_move(d)
		_nav_cd = 0.24
	elif sv.length() < 0.25:
		_nav_cd = minf(_nav_cd, 0.04)
	# (The page stands still once it's in: it's drawn again only when something changes.)
	var moving := _open_t < 1.0 or _page_t < 1.2 or _wiggle > 0.0
	var look := hash([_page, _place, _critter, _filter, _focus, _show_focus, UiStage.version, UiPuff.version, Game.gamepad_mode, size, Game.critters.size()])
	if moving or look != _look:
		_look = look
		queue_redraw()


func _input(event: InputEvent) -> void:
	var vp := get_viewport()
	if event is InputEventJoypadButton and event.pressed:
		_show_focus = true
		match event.button_index:
			JOY_BUTTON_B:
				_back()
			JOY_BUTTON_START:
				if _open_age > 0.12:
					_close()
			JOY_BUTTON_A:
				_activate(_focus)
			JOY_BUTTON_Y, JOY_BUTTON_X:
				_cycle_filter()
			JOY_BUTTON_DPAD_UP:
				_move(Vector2.UP)
			JOY_BUTTON_DPAD_DOWN:
				_move(Vector2.DOWN)
			JOY_BUTTON_DPAD_LEFT:
				_move(Vector2.LEFT)
			JOY_BUTTON_DPAD_RIGHT:
				_move(Vector2.RIGHT)
			JOY_BUTTON_LEFT_SHOULDER:
				_flip(-1)
			JOY_BUTTON_RIGHT_SHOULDER:
				_flip(1)
			_:
				return
		vp.set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE, KEY_BACKSPACE:
				_back()
			KEY_C:
				if _open_age > 0.12:
					_close()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_show_focus = true
				_activate(_focus)
			KEY_LEFT, KEY_A:
				_move(Vector2.LEFT)
			KEY_RIGHT, KEY_D:
				_move(Vector2.RIGHT)
			KEY_UP, KEY_W:
				_move(Vector2.UP)
			KEY_DOWN, KEY_S:
				_move(Vector2.DOWN)
			KEY_Q, KEY_PAGEUP:
				_flip(-1)
			KEY_E, KEY_PAGEDOWN:
				_flip(1)
			KEY_F:
				_cycle_filter()
			_:
				return
		vp.set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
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
		_swipe = down
		accept_event()
		return
	if up == Vector2.INF or _swipe == Vector2.INF:
		return
	accept_event()
	var from := _swipe
	_swipe = Vector2.INF
	_show_focus = false
	# A sideways swipe turns the page.
	var d := up - from
	if _page != Page.COVER and absf(d.x) > 90.0 and absf(d.x) > absf(d.y) * 1.6:
		_flip(-1 if d.x > 0.0 else 1)
		return
	if not card_rect().grow(40.0).has_point(from):
		_close()
		return
	for i in _targets.size():
		if (_targets[i].r as Rect2).grow(6.0).has_point(from):
			_focus = i
			_activate(i)
			return


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

var _base := Transform2D.IDENTITY


func _draw() -> void:
	var k := UiTheme.ease_out_back(_open_t)
	var cr := card_rect()
	var center := cr.get_center()
	_base = Transform2D(0.0, center) * Transform2D(0.0, Vector2.ONE * lerpf(0.80, 1.0, k), 0.0, Vector2.ZERO) * Transform2D(0.0, -center)
	draw_set_transform_matrix(_base)
	UiTheme.draw_story_rect(self, cr, PAPER, BINDING, 42, 14.0, {
		"border_w": 5, "shadow": 30, "stitch": Color(BINDING, 0.45), "stitch_inset": 12.0, "dots": Color(BINDING, 0.06)})
	match _page:
		Page.COVER:
			_draw_cover(cr)
		Page.PLACE:
			_draw_place(cr)
		Page.CRITTER:
			_draw_critter(cr)
	for i in _targets.size():
		_draw_target(i)
	if _show_focus and _focus >= 0 and _focus < _targets.size():
		var t: Dictionary = _targets[_focus]
		var r: Rect2 = (t.r as Rect2).grow(8.0)
		if t.do in ["place", "critter"]:
			draw_set_transform_matrix(_base * _wiggle_xf(_focus, r))
			_ring.set_corner_radius_all(30 if t.do == "place" else 22)
			_ring.draw(get_canvas_item(), r)
			draw_set_transform_matrix(_base)
		else:
			draw_arc(r.get_center(), r.size.x * 0.5, 0.0, TAU, 40, UiTheme.GOLD, 6.0, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## A card's own little turn as it lands, and a shake when it says no.
func _wiggle_xf(i: int, r: Rect2) -> Transform2D:
	var c := r.get_center()
	var rot := 0.0
	var sc := 1.0
	var t: Dictionary = _targets[i]
	if t.do == "critter" or t.do == "place":
		var n := i - _first_of(t.do)
		var u := clampf((_page_t - float(n) * 0.045) / 0.34, 0.0, 1.0)
		sc = lerpf(0.6, 1.0, UiTheme.ease_out_back(u))
		if t.do == "critter":
			rot = (float(posmod(hash(t.arg), 7)) - 3.0) * 0.008
	if i == _wiggle_i and _wiggle > 0.0:
		rot += sin(_wiggle * 40.0) * _wiggle * 0.25
	return Transform2D(0.0, c) * Transform2D(rot, Vector2.ONE * sc, 0.0, Vector2.ZERO) * Transform2D(0.0, -c)


func _first_of(what: String) -> int:
	for i in _targets.size():
		if _targets[i].do == what:
			return i
	return 0


func _appear(i: int) -> float:
	var n := i - _first_of(_targets[i].do)
	return clampf((_page_t - float(n) * 0.045) / 0.2, 0.0, 1.0)


func _draw_target(i: int) -> void:
	var t: Dictionary = _targets[i]
	var r: Rect2 = t.r
	var c := r.get_center()
	var rad := r.size.x * 0.5
	match t.do:
		"close":
			UiTheme.draw_close(self, c, 32.0)
			if Game.gamepad_mode and _page == Page.COVER:
				UiTheme.draw_pad_badge(self, c + Vector2(24, 24), "B", 15.0)
		"back":
			UiTheme.draw_gloss_circle(self, c, 32.0, BINDING, Color.WHITE)
			_arrow(c, 14.0, -1.0, Color.WHITE)
			if Game.gamepad_mode:
				UiTheme.draw_pad_badge(self, c + Vector2(24, 24), "B", 15.0)
		"prev", "next":
			UiTheme.draw_gloss_circle(self, c, rad - 2.0, UiTheme.AQUA, Color.WHITE)
			_arrow(c, rad * 0.42, -1.0 if t.do == "prev" else 1.0, Color.WHITE)
			if Game.gamepad_mode:
				UiTheme.draw_pad_badge(self, c + Vector2(0, rad + 14.0), "LB" if t.do == "prev" else "RB", 15.0)
		"filter":
			var on := int(t.arg) == _filter
			UiTheme.draw_gloss_circle(self, c, rad - 2.0, UiTheme.GOLD if on else Color(1.0, 0.95, 0.88), Color.WHITE, on)
			_filter_pict(int(t.arg), c, rad * 0.5, on)
		"speak":
			UiTheme.draw_gloss_circle(self, c, rad - 2.0, UiTheme.AQUA, Color.WHITE, _wiggle_i == i and _wiggle > 0.0)
			_speaker(c, rad * 0.5)
		"place":
			draw_set_transform_matrix(_base * _wiggle_xf(i, r))
			_draw_tile(r, t.arg, _appear(i))
			draw_set_transform_matrix(_base)
		"critter":
			var xf := _base * _wiggle_xf(i, r)
			draw_set_transform_matrix(xf)
			_draw_card(r, CritterCatalog.by_id(t.arg), _appear(i), xf)
			draw_set_transform_matrix(_base)


# --- The cover ----------------------------------------------------------------

func _draw_cover(cr: Rect2) -> void:
	UiTheme.draw_puffy(self, cr.position + Vector2(42, 70), "Critter Book", HORIZONTAL_ALIGNMENT_LEFT, -1, 50, Color(1.0, 0.72, 0.36), Color(0.52, 0.24, 0.06), {"sticker": true})
	var all := Game.critter_count()
	# The big number, with a magnifying glass.
	var txt := "%d / %d" % [all.x, all.y]
	var fs := 64
	var tw := UiTheme.font_bold().get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var mx := cr.get_center().x - (tw + 96.0) * 0.5
	_magnifier(Vector2(mx + 36.0, cr.position.y + 128.0), 34.0)
	UiTheme.draw_puffy(self, Vector2(mx + 96.0, cr.position.y + 150.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE, Color(0.52, 0.24, 0.06), {"sticker": true})
	var bar := Rect2(Vector2(cr.get_center().x - cr.size.x * 0.30, cr.position.y + 184.0), Vector2(cr.size.x * 0.60, 30.0))
	UiTheme.draw_tube(self, bar, float(all.x) / maxf(1.0, float(all.y)), UiTheme.GOLD)
	# Three kinds.
	var kw := minf(250.0, (cr.size.x - 120.0) / 3.0)
	for kind in 3:
		var n := Game.critter_count("", kind)
		var col: Color = KIND_COLS[kind]
		var r := Rect2(Vector2(cr.get_center().x + (float(kind) - 1.5) * (kw + 20.0) + 10.0, cr.position.y + 232.0), Vector2(kw, 66.0))
		UiTheme.draw_story_rect(self, r, col.lerp(Color.WHITE, 0.25), Color.WHITE, 32, 7.0, {"border_w": 4, "shadow": 8, "lip": col.darkened(0.2)})
		var ic := r.position + Vector2(36.0, 30.0)
		UiTheme.draw_gloss_circle(self, ic, 24.0, col.darkened(0.08), Color.WHITE)
		_kind_pict(kind, ic, 15.0, Color.WHITE)
		var s := "%d/%d" % [n.x, n.y]
		UiTheme.draw_puffy(self, Vector2(r.position.x + 66.0, r.position.y + 30.0), s, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 76.0, 26, Color.WHITE, col.darkened(0.55), {"shadow": 0.1})
		draw_string(UiTheme.font_bold(), Vector2(r.position.x + 66.0, r.position.y + 54.0), CritterCatalog.KIND_NAMES[kind], HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 76.0, 16, col.darkened(0.55))


func _draw_tile(r: Rect2, id: String, appear: float) -> void:
	var col := _place_col(id)
	var n := Game.critter_count(id)
	var locked := _locked(id)
	var done := n.y > 0 and n.x >= n.y
	var fill := Color(0.80, 0.80, 0.88) if locked else (UiTheme.GOLD if done else col.lerp(Color.WHITE, 0.30))
	var a := appear
	UiTheme.draw_story_rect(self, r, Color(fill, a), Color(1, 1, 1, a), 28, 7.0, {"border_w": 4, "shadow": 10, "lip": fill.darkened(0.2)})
	var ir := clampf(minf(r.size.x, r.size.y) * 0.24, 18.0, 44.0)
	var ic := Vector2(r.get_center().x, r.position.y + r.size.y * 0.42)
	if locked:
		KidUi.draw_lock_hint(self, ic, ir * 0.55, "yarn", str(Cannon.SKY_GATE))
	else:
		draw_arc(ic, ir + 9.0, 0.0, TAU, 48, Color(1, 1, 1, 0.6), 7.0, true)
		if n.x > 0:
			draw_arc(ic, ir + 9.0, -PI * 0.5, -PI * 0.5 + TAU * float(n.x) / float(maxi(1, n.y)), 48, Color.WHITE if done else col.darkened(0.3), 7.0, true)
		UiTheme.draw_gloss_circle(self, ic, ir, col, Color.WHITE)
		_place_icon(id, ic, ir * 0.66)
	var name := CritterCatalog.place_name(id)
	var nfs := UiTheme.fit_size(name, 18, r.size.x - 16.0)
	draw_string(UiTheme.font_bold(), Vector2(r.position.x + 8.0, r.end.y - 52.0), name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16.0, nfs, fill.darkened(0.6))
	UiTheme.draw_puffy(self, Vector2(r.position.x, r.end.y - 16.0), "%d/%d" % [n.x, n.y], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 26, Color.WHITE, fill.darkened(0.55), {"shadow": 0.1})
	if done:
		_sticker_star(r.position + Vector2(r.size.x - 16.0, 14.0), 20.0)


func _filter_pict(f: int, c: Vector2, s: float, on: bool) -> void:
	var col := Color.WHITE if on else Color(0.62, 0.42, 0.24)
	match f:
		0:
			for k in 4:
				var o := Vector2(-0.5 + float(k % 2), -0.5 + floorf(float(k) / 2.0)) * s * 0.95
				draw_rect(Rect2(c + o - Vector2(s, s) * 0.36, Vector2(s, s) * 0.72), col)
		1:
			KidUi.draw_icon_flat(self, "check", c, s * 1.1, UiTheme.MINT.darkened(0.1) if not on else Color.WHITE)
		2:
			# A question mark in a bush.
			for k in 3:
				UiTheme.draw_disc(self, c + Vector2((float(k) - 1.0) * s * 0.62, s * 0.35 - (0.25 if k == 1 else 0.0) * s), s * 0.55, Color(0.36, 0.70, 0.36))
			draw_string(UiTheme.font_bold(), c + Vector2(-s, s * 0.45), "?", HORIZONTAL_ALIGNMENT_CENTER, s * 2.0, int(s * 1.5), Color.WHITE)


# --- A place's page -------------------------------------------------------------

func _draw_place(cr: Rect2) -> void:
	var col := _place_col(_place)
	var ic := Vector2(cr.position.x + 132.0, cr.position.y + 50.0)
	UiTheme.draw_gloss_circle(self, ic, 32.0, col, Color.WHITE)
	_place_icon(_place, ic, 21.0)
	var n := Game.critter_count(_place)
	var name := CritterCatalog.place_name(_place)
	var room := (_close_center().x - 330.0) - (ic.x + 46.0) - 150.0
	var fs := UiTheme.fit_size(name, 42, room)
	UiTheme.draw_puffy(self, Vector2(ic.x + 46.0, ic.y + fs * 0.36), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.lerp(Color.WHITE, 0.15), col.darkened(0.66), {"sticker": true, "shadow": 0.1})
	var nw := UiTheme.font_bold().get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	KidUi.draw_counter_pill(self, Rect2(Vector2(ic.x + 62.0 + nw, ic.y - 27.0), Vector2(136.0, 54.0)), "paw", "%d/%d" % [n.x, n.y], col.lerp(Color.WHITE, 0.2), col.darkened(0.55), 24)
	if _shown(_place).is_empty():
		var c := cr.get_center() + Vector2(0, 40)
		if _filter == 1:
			_filter_pict(2, c, 60.0, false)
		else:
			_sticker_star(c, 60.0)


## A polaroid: the photo (or its dark shape), then its name and stars, or its hints.
func _draw_card(r: Rect2, c: Dictionary, appear: float, xf: Transform2D) -> void:
	if appear <= 0.0:
		return
	var got := Game.has_critter(c.id)
	UiTheme.draw_story_rect(self, r, Color.WHITE, Color(0.92, 0.88, 0.84), 16, 5.0, {"border_w": 2, "shadow": 10})
	var pad := r.size.x * 0.07
	var side := minf(r.size.x - pad * 2.0, r.size.y * 0.66)
	var photo := Rect2(Vector2(r.get_center().x - side * 0.5, r.position.y + pad), Vector2(side, side))
	var col := _place_col(c.place)
	UiTheme.draw_story_rect(self, photo, col.lerp(Color.WHITE, 0.55) if got else Color(0.30, 0.36, 0.62), Color(0, 0, 0, 0), 10, 0.0, {"border_w": 0, "shadow": 0, "sheen": 0.0})
	_oval(photo.get_center() + Vector2(0, side * 0.34), side * 0.38, side * 0.09, Color(col.darkened(0.15), 0.55) if got else Color(0.18, 0.22, 0.46))
	_photo(c.id, photo.grow(-3.0), got)
	_kind_badge(int(c.kind), photo.position + Vector2(4.0, 4.0), clampf(side * 0.12, 10.0, 18.0))
	var below := Rect2(Vector2(r.position.x + 6.0, photo.end.y + 2.0), Vector2(r.size.x - 12.0, r.end.y - photo.end.y - 8.0))
	var fs := clampi(int(r.size.x * 0.115), 12, 22)
	if got:
		var lines := _two_lines(str(c.name), fs, below.size.x)
		var lfs: int = lines[0]
		var y := below.position.y + float(lfs) + 2.0
		for k in range(1, lines.size()):
			draw_string(UiTheme.font_bold(), Vector2(below.position.x, y), lines[k], HORIZONTAL_ALIGNMENT_CENTER, below.size.x, lfs, INK)
			y += float(lfs) + 1.0
		_stars(Vector2(below.get_center().x, below.end.y - 10.0), int(c.stars), clampf(fs * 0.34, 4.0, 7.0))
		draw_string(UiTheme.font_bold(), Vector2(below.position.x + 2.0, below.end.y - 4.0), "#%d" % c.n, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(11, fs - 6), Color(INK, 0.5))
		if int(Game.critters.get(c.id, 0)) > _seen:
			var np := photo.position + Vector2(side - 10.0, 10.0)
			draw_set_transform_matrix(_base * Transform2D(0.0, np) * Transform2D(0.25, Vector2.ZERO) * Transform2D(0.0, -np))
			UiTheme.draw_puffy(self, np + Vector2(-30, 8), "NEW!", HORIZONTAL_ALIGNMENT_CENTER, 60, 18, Color.WHITE, UiTheme.CORAL.darkened(0.3), {"sticker": true, "shadow": 0.0})
			draw_set_transform_matrix(xf)
	else:
		var hints := CritterSpots.hints(c.id)
		var hr := clampf(minf(below.size.y * 0.30, below.size.x / 7.0), 9.0, 20.0)
		var y := below.get_center().y + 4.0
		for k in hints.size():
			_hint_chip(hints[k], Vector2(below.get_center().x + (float(k) - float(hints.size() - 1) * 0.5) * hr * 2.3, y), hr)
		if hints.is_empty():
			_hint_chip("shore" if c.place == "whisker_sea" else "eye", Vector2(below.get_center().x, y), hr)
		draw_string(UiTheme.font_bold(), Vector2(below.position.x + 2.0, below.end.y - 2.0), "#%d" % c.n, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(11, fs - 6), Color(INK, 0.45))


## Its photo: in colour once found, a dark shape with a "?" while it hides.
func _photo(id: String, r: Rect2, got: bool) -> void:
	var t := UiStage.shot("critter:" + id)
	if t:
		if got:
			draw_texture_rect(t, r, false)
		else:
			draw_texture_rect(t, r.grow(-r.size.x * 0.02), false, NIGHT)
	elif got:
		KidUi.draw_icon(self, "paw", r.get_center(), r.size.x * 0.26, Color(1, 1, 1, 0.9))
	if not got:
		var fs := int(r.size.x * 0.42)
		UiTheme.draw_puffy(self, Vector2(r.position.x, r.get_center().y + fs * 0.36), "?", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, Color(0.80, 0.88, 1.0, 0.92), Color(0.08, 0.10, 0.30), {"shadow": 0.0})


# --- A critter's page -------------------------------------------------------------

func _draw_critter(cr: Rect2) -> void:
	var c := CritterCatalog.by_id(_critter)
	if c.is_empty():
		return
	var got := Game.has_critter(_critter)
	var col := _place_col(c.place)
	var st := _stage_rect(cr)
	UiTheme.draw_story_rect(self, st, col.lerp(Color.WHITE, 0.5) if got else Color(0.28, 0.34, 0.62), Color.WHITE, 34, 8.0, {"border_w": 5, "shadow": 12, "sheen": 0.2})
	_oval(st.get_center() + Vector2(0, st.size.y * 0.30), st.size.x * 0.32, st.size.y * 0.06, Color(col.darkened(0.2), 0.5) if got else Color(0.16, 0.20, 0.44))
	if not got:
		var side := minf(st.size.x, st.size.y * 0.74) * 0.86
		_photo(_critter, Rect2(Vector2(st.get_center().x - side * 0.5, st.position.y + 18.0), Vector2(side, side)), false)
		var hints := CritterSpots.hints(_critter)
		var hr := 34.0
		for k in hints.size():
			_hint_chip(hints[k], Vector2(st.get_center().x + (float(k) - float(hints.size() - 1) * 0.5) * hr * 2.5, st.end.y - hr - 20.0), hr)
	elif not UiStage.enabled():
		_photo(_critter, st.grow(-40.0), true)
	# Who it is.
	var info := _info_rect(cr)
	var x := info.position.x
	var y := info.position.y + 6.0
	var kind := int(c.kind)
	var kc: Color = KIND_COLS[kind]
	var rib := Rect2(Vector2(x, y), Vector2(150.0, 44.0))
	UiTheme.draw_story_rect(self, rib, kc, Color.WHITE, 22, 5.0, {"border_w": 3, "shadow": 6})
	_kind_pict(kind, rib.position + Vector2(24.0, 21.0), 13.0, Color.WHITE)
	draw_string(UiTheme.font_bold(), rib.position + Vector2(44.0, 30.0), CritterCatalog.KIND_NAMES[kind], HORIZONTAL_ALIGNMENT_LEFT, 100.0, 21, Color.WHITE)
	draw_string(UiTheme.font_bold(), Vector2(rib.end.x + 14.0, y + 31.0), "#%d" % c.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(INK, 0.55))
	_stars(Vector2(rib.end.x + 120.0, y + 22.0), int(c.stars), 9.0)
	var name := str(c.name) if got else "? ? ?"
	var lines := _two_lines(name, 46, info.size.x)
	var nfs: int = lines[0]
	y += 58.0
	for k in range(1, lines.size()):
		y += float(nfs) + 6.0
		UiTheme.draw_puffy(self, Vector2(x, y), lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1, nfs, col.lerp(Color.WHITE, 0.2) if got else Color(0.78, 0.84, 1.0), col.darkened(0.62) if got else NIGHT, {"sticker": true, "shadow": 0.1})
	# Where it lives.
	y += 22.0
	var pc := Vector2(x + 22.0, y + 22.0)
	UiTheme.draw_gloss_circle(self, pc, 22.0, col, Color.WHITE)
	_place_icon(c.place, pc, 14.0)
	draw_string(UiTheme.font_bold(), Vector2(x + 54.0, y + 31.0), CritterCatalog.place_name(c.place), HORIZONTAL_ALIGNMENT_LEFT, info.size.x - 60.0, 24, col.darkened(0.55))
	y += 58.0
	# Its fun fact, or where to look.
	var speak_top := info.end.y - 96.0
	var room := speak_top - y - 10.0
	var text := str(c.fact) if got else str(c.hides)
	var tfs := (30 if got else 26) if info.size.x > 420.0 else 22
	var fr := UiTheme.font_regular()
	var th := fr.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, info.size.x - 40.0, tfs).y
	# Found: the fact on top and, under it, where it was hiding.
	var where_h := 128.0 if got and room - (th + 40.0) > 128.0 + 16.0 else 0.0
	var tb := Rect2(Vector2(x, y), Vector2(info.size.x, room - (where_h + 16.0 if where_h > 0.0 else 0.0)))
	if tb.size.y > 60.0:
		UiTheme.draw_story_rect(self, tb, Color(1.0, 0.94, 0.84), Color.WHITE, 24, 4.0, {"border_w": 3, "shadow": 6})
		var max_lines := maxi(1, int((tb.size.y - 24.0) / (float(tfs) * 1.3)))
		draw_multiline_string(fr, tb.position + Vector2(20.0, 18.0 + float(tfs)), text, HORIZONTAL_ALIGNMENT_LEFT, tb.size.x - 40.0, tfs, max_lines, INK)
	if where_h > 0.0:
		var wb := Rect2(Vector2(x, tb.end.y + 16.0), Vector2(info.size.x, where_h))
		UiTheme.draw_story_rect(self, wb, col.lerp(Color.WHITE, 0.8), Color.WHITE, 24, 4.0, {"border_w": 3, "shadow": 6})
		var hints := CritterSpots.hints(_critter)
		var hr := 28.0
		var hx := wb.position.x + 22.0 + hr
		for k in hints.size():
			_hint_chip(hints[k], Vector2(hx + float(k) * hr * 2.3, wb.get_center().y), hr)
		var tx := hx + float(hints.size()) * hr * 2.3 - hr + 6.0 if not hints.is_empty() else wb.position.x + 22.0
		var ww := wb.end.x - tx - 22.0
		var wfs := 22
		var wh := fr.get_multiline_string_size(str(c.hides), HORIZONTAL_ALIGNMENT_LEFT, ww, wfs, 3).y
		var wy := wb.get_center().y - minf(wh, float(wfs) * 3.9) * 0.5 + fr.get_ascent(wfs)
		draw_multiline_string(fr, Vector2(tx, wy), str(c.hides), HORIZONTAL_ALIGNMENT_LEFT, ww, wfs, 3, col.darkened(0.6))
	# A legend's quest: the tokens she has touched.
	var q := CritterSpots.quest(_critter)
	var pr := CritterSpots.quest_progress(_critter)
	if not got and pr.y > 0:
		var qx := info.position.x + 110.0
		var qy := info.end.y - 46.0
		for k in pr.y:
			var tc := Vector2(qx + float(k) * 52.0, qy)
			if k < pr.x:
				UiTheme.draw_gloss_circle(self, tc, 22.0, UiTheme.GOLD, Color.WHITE)
				_pict("token:" + str(q.get("look", "")), tc, 13.0)
			else:
				UiTheme.draw_disc(self, tc, 22.0, Color(0.5, 0.4, 0.3, 0.25))
				_pict("token:" + str(q.get("look", "")), tc, 12.0)


# ---------------------------------------------------------------------------
# Little pictures
# ---------------------------------------------------------------------------

func _place_col(id: String) -> Color:
	for p in CritterCatalog.PLACES:
		if p.id == id:
			return p.col
	return UiTheme.MINT


func _place_icon(id: String, c: Vector2, r: float) -> void:
	if id == "whisker_sea":
		_waves(c, r, Color.WHITE)
	else:
		KidUi.draw_icon(self, id, c, r, _place_col(id).lerp(Color.WHITE, 0.82))


## Splits a name into one or two lines that fit: [font size, line, (line)].
func _two_lines(text: String, fs: int, w: float) -> Array:
	var fb := UiTheme.font_bold()
	if fb.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= w or not text.contains(" "):
		return [UiTheme.fit_size(text, fs, w), text]
	var best := 0
	var best_d := INF
	for i in text.length():
		if text[i] == " ":
			var d := absf(float(i) - float(text.length()) * 0.5)
			if d < best_d:
				best_d = d
				best = i
	var a := text.substr(0, best)
	var b := text.substr(best + 1)
	return [mini(UiTheme.fit_size(a, fs, w), UiTheme.fit_size(b, fs, w)), a, b]


func _stars(c: Vector2, n: int, r: float) -> void:
	for k in 4:
		var p := c + Vector2((float(k) - 1.5) * r * 2.6, 0.0)
		if k < n:
			_star(p, r * 1.25, UiTheme.GOLD, Color(0.62, 0.40, 0.06))
		else:
			UiTheme.draw_disc(self, p, r * 0.45, Color(INK, 0.18))


func _star(c: Vector2, r: float, col: Color, edge := Color.TRANSPARENT) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := TAU * float(i) / 10.0 - PI * 0.5
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.46))
	if edge.a > 0.0:
		var out := pts.duplicate()
		out.append(pts[0])
		draw_polyline(out, edge, maxf(1.5, r * 0.16), true)
	draw_colored_polygon(pts, col)


func _sticker_star(c: Vector2, r: float) -> void:
	_star(c + Vector2(0, 3), r * 1.18, Color(0.5, 0.3, 0.05, 0.3))
	_star(c, r * 1.18, Color.WHITE)
	_star(c, r, UiTheme.GOLD)


func _oval(c: Vector2, rx: float, ry: float, col: Color, rot := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	draw_colored_polygon(pts, col)


func _arrow(c: Vector2, s: float, dir: float, col: Color) -> void:
	var tip := c + Vector2(s * dir, 0.0)
	draw_polyline(PackedVector2Array([c + Vector2(-s * 0.2 * dir, -s), tip, c + Vector2(-s * 0.2 * dir, s)]), col, s * 0.42, true)


func _speaker(c: Vector2, s: float) -> void:
	var box := PackedVector2Array([c + Vector2(-s, -s * 0.38), c + Vector2(-s * 0.45, -s * 0.38), c + Vector2(s * 0.15, -s * 0.9),
		c + Vector2(s * 0.15, s * 0.9), c + Vector2(-s * 0.45, s * 0.38), c + Vector2(-s, s * 0.38)])
	draw_colored_polygon(box, Color.WHITE)
	for k in 2:
		draw_arc(c + Vector2(s * 0.2, 0), s * (0.5 + 0.38 * k), -0.8, 0.8, 12, Color.WHITE, s * 0.18, true)


func _magnifier(c: Vector2, r: float) -> void:
	draw_line(c + Vector2(r * 0.7, r * 0.7), c + Vector2(r * 1.45, r * 1.45), Color(0.52, 0.30, 0.14), r * 0.34, true)
	UiTheme.draw_gloss_circle(self, c, r, Color(0.70, 0.90, 1.0), Color(0.52, 0.30, 0.14))
	KidUi.draw_icon(self, "paw", c, r * 0.6, Color(0.40, 0.62, 0.86))


func _waves(c: Vector2, s: float, col: Color) -> void:
	for k in 2:
		var pts := PackedVector2Array()
		for i in 13:
			var u := float(i) / 12.0
			pts.append(c + Vector2((u - 0.5) * s * 1.9, (float(k) - 0.5) * s * 0.75 + sin(u * TAU * 1.5) * s * 0.18))
		draw_polyline(pts, col, s * 0.22, true)


## Real is a leaf, Legend a star, Wonder a lollipop.
func _kind_pict(kind: int, c: Vector2, s: float, col: Color) -> void:
	match kind:
		CritterCatalog.REAL:
			_oval(c, s * 0.95, s * 0.52, col, -0.7)
			draw_line(c + Vector2(-s * 0.75, s * 0.62), c + Vector2(s * 0.55, -s * 0.5), KIND_COLS[0].darkened(0.1) if col == Color.WHITE else Color.WHITE, s * 0.14, true)
		CritterCatalog.LEGEND:
			_star(c, s * 1.05, col)
		_:
			draw_line(c + Vector2(0, s * 0.1), c + Vector2(0, s * 1.05), col, s * 0.22, true)
			UiTheme.draw_disc(self, c + Vector2(0, -s * 0.25), s * 0.62, col)
			draw_arc(c + Vector2(0, -s * 0.25), s * 0.32, 0.0, PI * 1.5, 12, KIND_COLS[2], s * 0.16, true)


func _kind_badge(kind: int, at: Vector2, r: float) -> void:
	var c := at + Vector2(r, r)
	UiTheme.draw_gloss_circle(self, c, r, KIND_COLS[kind], Color.WHITE, false, 0.0, 1.5)
	_kind_pict(kind, c, r * 0.62, Color.WHITE)


func _hint_chip(h: String, c: Vector2, r: float) -> void:
	UiTheme.draw_gloss_circle(self, c, r, CHIP, Color.WHITE, false, 0.0, maxf(1.0, r * 0.08))
	draw_arc(c, r - 1.0, 0.0, TAU, 28, Color(0.86, 0.70, 0.52), maxf(1.5, r * 0.08), true)
	_pict(h, c, r * 0.62)


## The picture for a hint (CritterSpots.hints): when, what to do, where.
func _pict(h: String, c: Vector2, s: float) -> void:
	match h:
		"sun":
			for k in 8:
				var d := Vector2.RIGHT.rotated(TAU * float(k) / 8.0)
				draw_line(c + d * s * 0.66, c + d * s * 1.0, Color(1.0, 0.66, 0.12), s * 0.18, true)
			UiTheme.draw_disc(self, c, s * 0.52, Color(1.0, 0.76, 0.18))
		"sunset":
			var hz := c.y + s * 0.3
			var pts := PackedVector2Array()
			for i in 13:
				var a := PI + PI * float(i) / 12.0
				pts.append(Vector2(c.x, hz) + Vector2(cos(a), sin(a)) * s * 0.62)
			draw_colored_polygon(pts, Color(1.0, 0.50, 0.30))
			for k in 3:
				var d := Vector2.UP.rotated((float(k) - 1.0) * 0.7)
				draw_line(Vector2(c.x, hz) + d * s * 0.82, Vector2(c.x, hz) + d * s * 1.08, Color(1.0, 0.58, 0.30), s * 0.16, true)
			draw_line(Vector2(c.x - s, hz + s * 0.06), Vector2(c.x + s, hz + s * 0.06), Color(0.96, 0.40, 0.46), s * 0.2, true)
		"moon":
			UiTheme.draw_disc(self, c, s * 0.78, Color(0.98, 0.84, 0.36))
			UiTheme.draw_disc(self, c + Vector2(s * 0.42, -s * 0.26), s * 0.64, CHIP)
		"meow":
			KidUi.draw_icon_flat(self, "cat", c, s, Color(0.96, 0.60, 0.30))
		"sit", "emote:sit":
			draw_rect(Rect2(c + Vector2(-s * 0.7, -s * 0.9), Vector2(s * 0.3, s * 1.3)), Color(0.70, 0.46, 0.30))
			UiTheme.draw_story_rect(self, Rect2(c + Vector2(-s * 0.9, -s * 0.05), Vector2(s * 1.8, s * 0.6)), UiTheme.LAVENDER, Color(0, 0, 0, 0), int(s * 0.3), 0.0, {"border_w": 0, "shadow": 0})
			draw_line(c + Vector2(-s * 0.7, s * 0.55), c + Vector2(-s * 0.7, s * 0.95), Color(0.70, 0.46, 0.30), s * 0.2)
			draw_line(c + Vector2(s * 0.7, s * 0.55), c + Vector2(s * 0.7, s * 0.95), Color(0.70, 0.46, 0.30), s * 0.2)
		"nap":
			var fb := UiTheme.font_bold()
			draw_string(fb, c + Vector2(-s * 0.95, s * 0.55), "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(s * 1.5), UiTheme.LAVENDER.darkened(0.2))
			draw_string(fb, c + Vector2(s * 0.1, -s * 0.05), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(s * 1.0), UiTheme.LAVENDER)
		"play":
			UiTheme.draw_disc(self, c, s * 0.82, UiTheme.CORAL)
			draw_arc(c + Vector2(-s * 0.9, 0), s * 0.9, -0.9, 0.9, 12, Color.WHITE, s * 0.16, true)
			draw_arc(c + Vector2(s * 0.9, 0), s * 0.9, PI - 0.9, PI + 0.9, 12, Color.WHITE, s * 0.16, true)
		"ride":
			_dolphin(c, s)
		"climb":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.8, -s * 0.1), c + Vector2(-s * 0.8, -s * 0.1)]), UiTheme.MINT)
			draw_rect(Rect2(c + Vector2(-s * 0.28, -s * 0.15), Vector2(s * 0.56, s * 1.1)), UiTheme.MINT)
		"shore":
			_waves(c, s, UiTheme.AQUA)
		"all":
			KidUi.draw_icon_flat(self, "heart", c + Vector2(0, -s * 0.15), s * 0.8, UiTheme.CORAL)
			UiTheme.draw_puffy(self, c + Vector2(-s, s * 0.95), "99", HORIZONTAL_ALIGNMENT_CENTER, s * 2.0, int(s * 0.9), Color.WHITE, UiTheme.CORAL.darkened(0.4), {"shadow": 0.0})
		"eye":
			KidUi.draw_icon_flat(self, "eye", c, s, Color(0.40, 0.46, 0.70))
		"emote:dance", "near:DanceStage":
			KidUi.draw_icon_flat(self, "music", c, s, UiTheme.LAVENDER.darkened(0.1))
		"emote:purr":
			KidUi.draw_icon_flat(self, "heart", c, s * 0.9, UiTheme.CORAL)
		"emote:wave":
			KidUi.draw_icon_flat(self, "hands", c, s, Color(0.96, 0.60, 0.30))
		"emote:roll":
			KidUi.draw_icon_flat(self, "again", c, s, UiTheme.AQUA.darkened(0.1))
		"near:Campfire", "token:foxfire":
			_flame(c, s, Color(1.0, 0.52, 0.20) if h == "near:Campfire" else Color(0.36, 0.74, 1.0))
		"near:Lighthouse":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.4, s), c + Vector2(s * 0.4, s), c + Vector2(s * 0.24, -s * 0.5), c + Vector2(-s * 0.24, -s * 0.5)]), Color(0.96, 0.36, 0.36))
			draw_rect(Rect2(c + Vector2(-s * 0.34, s * 0.1), Vector2(s * 0.68, s * 0.26)), Color.WHITE)
			UiTheme.draw_disc(self, c + Vector2(0, -s * 0.72), s * 0.3, Color(1.0, 0.82, 0.30))
		"near:Slide":
			draw_line(c + Vector2(-s * 0.8, -s * 0.8), c + Vector2(-s * 0.8, s), Color(0.70, 0.46, 0.30), s * 0.18, true)
			draw_polyline(PackedVector2Array([c + Vector2(-s * 0.8, -s * 0.8), c + Vector2(0, -s * 0.2), c + Vector2(s * 0.6, s * 0.6), c + Vector2(s, s * 0.75)]), UiTheme.AQUA, s * 0.3, true)
		"near:SwingSet":
			draw_polyline(PackedVector2Array([c + Vector2(-s, s), c + Vector2(-s * 0.6, -s * 0.8), c + Vector2(s * 0.6, -s * 0.8), c + Vector2(s, s)]), Color(0.70, 0.46, 0.30), s * 0.18, true)
			draw_line(c + Vector2(-s * 0.2, -s * 0.8), c + Vector2(-s * 0.2, s * 0.3), Color(0.5, 0.5, 0.55), s * 0.08)
			draw_line(c + Vector2(s * 0.2, -s * 0.8), c + Vector2(s * 0.2, s * 0.3), Color(0.5, 0.5, 0.55), s * 0.08)
			draw_rect(Rect2(c + Vector2(-s * 0.35, s * 0.25), Vector2(s * 0.7, s * 0.2)), UiTheme.CORAL)
		"near:Trampoline":
			for x: float in [-0.6, 0.6]:
				draw_line(c + Vector2(s * x, s * 0.2), c + Vector2(s * x * 1.2, s * 0.9), Color(0.5, 0.5, 0.55), s * 0.16, true)
			_oval(c + Vector2(0, s * 0.1), s * 0.95, s * 0.32, UiTheme.AQUA)
			_oval(c + Vector2(0, s * 0.06), s * 0.7, s * 0.2, Color(0.20, 0.24, 0.40))
			UiTheme.draw_disc(self, c + Vector2(0, -s * 0.6), s * 0.24, UiTheme.CORAL)
		"near:Roundabout":
			_oval(c, s * 0.95, s * 0.45, UiTheme.GOLD)
			draw_line(c + Vector2(0, -s * 0.9), c, Color(0.5, 0.5, 0.55), s * 0.16, true)
			draw_line(c + Vector2(-s * 0.5, -s * 0.5), c + Vector2(s * 0.5, -s * 0.5), Color(0.5, 0.5, 0.55), s * 0.14, true)
		"token:shell":
			for k in 5:
				var a := PI + PI * (float(k) + 0.5) / 5.0
				draw_line(c + Vector2(0, s * 0.6), c + Vector2(0, s * 0.6) + Vector2(cos(a), sin(a)) * s * 1.2, Color(0.96, 0.56, 0.62), s * 0.36, true)
			UiTheme.draw_disc(self, c + Vector2(0, s * 0.6), s * 0.24, Color(0.96, 0.56, 0.62))
		"token:paw":
			KidUi.draw_icon_flat(self, "paw", c, s, Color(0.56, 0.62, 0.82))
		"token:egg":
			_oval(c, s * 0.66, s * 0.9, Color(0.86, 0.96, 0.80))
			for p: Vector2 in [Vector2(-0.2, -0.3), Vector2(0.25, 0.1), Vector2(-0.15, 0.45)]:
				UiTheme.draw_disc(self, c + p * s, s * 0.12, Color(0.40, 0.66, 0.36))
		"token:feather":
			_oval(c, s * 0.35, s * 0.95, Color(1.0, 0.56, 0.22), 0.6)
			draw_line(c + Vector2(-s * 0.7, s * 0.95), c + Vector2(s * 0.45, -s * 0.6), Color(0.80, 0.30, 0.12), s * 0.1, true)
		"token:flower":
			for k in 5:
				UiTheme.draw_disc(self, c + Vector2.UP.rotated(TAU * float(k) / 5.0) * s * 0.52, s * 0.4, Color(0.80, 0.66, 1.0))
			UiTheme.draw_disc(self, c, s * 0.3, UiTheme.GOLD)
		"token:cloud":
			for p: Vector3 in [Vector3(-0.45, 0.15, 0.45), Vector3(0.45, 0.15, 0.45), Vector3(0, -0.15, 0.6)]:
				UiTheme.draw_disc(self, c + Vector2(p.x, p.y) * s, p.z * s, Color(0.62, 0.82, 1.0))
		_:
			draw_string(UiTheme.font_bold(), c + Vector2(-s, s * 0.5), "?", HORIZONTAL_ALIGNMENT_CENTER, s * 2.0, int(s * 1.4), Color(INK, 0.6))


func _flame(c: Vector2, s: float, col: Color) -> void:
	var base := c + Vector2(0, s * 0.3)
	var pts := PackedVector2Array([c + Vector2(0, -s)])
	for i in 13:
		var a := lerpf(-0.3, PI + 0.3, float(i) / 12.0)
		pts.append(base + Vector2(cos(a), sin(a)) * s * 0.62)
	draw_colored_polygon(pts, col)
	_oval(base + Vector2(0, s * 0.05), s * 0.26, s * 0.34, col.lerp(Color.WHITE, 0.6))


func _dolphin(c: Vector2, s: float) -> void:
	var portrait := UiStage.shot("ride:dolphin:classic")
	if portrait:
		var side := Vector2.ONE * s * 2.2
		draw_texture_rect(portrait, Rect2(c - side * 0.5, side), false)
		_waves(c + Vector2(0, s * 0.75), s * 0.5, UiTheme.AQUA)
		return
	var col := Color(0.36, 0.62, 0.92)
	_oval(c, s * 0.95, s * 0.42, col, -0.25)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.1, -s * 0.3), c + Vector2(s * 0.2, -s * 0.85), c + Vector2(s * 0.3, -s * 0.3)]), col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, s * 0.1), c + Vector2(-s * 1.15, -s * 0.35), c + Vector2(-s * 1.1, s * 0.5)]), col)
	UiTheme.draw_disc(self, c + Vector2(s * 0.55, -s * 0.18), s * 0.09, Color.WHITE)
	_waves(c + Vector2(0, s * 0.75), s * 0.5, UiTheme.AQUA)

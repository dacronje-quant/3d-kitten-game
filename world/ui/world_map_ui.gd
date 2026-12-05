class_name WorldMapUI
extends Control
## Interactive Archipelago Map: a toy sea in a tray (MapTable) with all 9 Whisker
## Isles as little 3D models and her own kitten standing where she is. Names,
## Golden Yarn counts, race medals and rescue hearts are pinned on top; tap an
## island (or steer to it) to see what's there.

signal closed
## Turn to this island's page of the Critter Book (its paw counter, or Y / C).
signal book_wanted(place: String)

const BIOME_COLORS := {
	"home_meadow": Color(0.46, 0.80, 0.42),
	"beach_bay": Color(0.98, 0.84, 0.50),
	"mushroom_forest": Color(0.86, 0.38, 0.52),
	"candy_clouds": Color(1.0, 0.68, 0.84),
	"snowy_peaks": Color(0.84, 0.94, 1.0),
	"wizards_tower": Color(0.62, 0.48, 0.96),
	"fairy_ballet": Color(1.0, 0.76, 0.90),
	"jungle_forest": Color(0.32, 0.68, 0.36),
	"sky_castle": Color(1.0, 0.86, 0.38),
}

const TITLES := {
	"home_meadow": "Home Meadow",
	"beach_bay": "Beach Bay",
	"mushroom_forest": "Mushroom Forest",
	"candy_clouds": "Candy Clouds",
	"snowy_peaks": "Snowy Peaks",
	"wizards_tower": "Wizard's Tower",
	"fairy_ballet": "Fairy Ballet Isle",
	"jungle_forest": "Jungle Forest",
	"sky_castle": "Sky Castle",
}

var _open_t := 0.0
var _pulse_t := 0.0
var _nav_cd := 0.0
var _open_age := 0.0
var _selected := ""
var _look := 0
var _islands: Array[Dictionary] = []   # [{id, pos: Vector2, radius: float}]
var _table: MapTable
var _pins: Control
var _bg: ColorRect
var _info_paw := Rect2()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_selected = Game.current_island if TITLES.has(Game.current_island) else "home_meadow"
	_collect_islands()
	_bg = UiTheme.backdrop(Color(0.46, 0.76, 1.0))
	_bg.show_behind_parent = true
	_bg.modulate.a = 0.0
	add_child(_bg)
	_table = MapTable.new()
	_table.isles = _islands
	_table.selected = _selected
	add_child(_table)
	_pins = Control.new()
	_pins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pins.draw.connect(_draw_pins)
	add_child(_pins)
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
	var oc := _ocean_rect().grow(-7.0)
	_table.position = oc.position
	_table.size = oc.size
	_pins.position = oc.position
	_pins.size = oc.size
	queue_redraw()


func _collect_islands() -> void:
	_islands.clear()
	_islands.append({"id": "home_meadow", "pos": Vector2.ZERO, "radius": 42.0})
	var streamer := get_tree().get_first_node_in_group("island_streamer") as IslandStreamer
	if streamer:
		for d in streamer.distant:
			if is_instance_valid(d):
				_islands.append({
					"id": d.island_id(),
					"pos": Vector2(d.global_position.x, d.global_position.z),
					"radius": d.radius,
				})


func card_rect() -> Rect2:
	var w := clampf(size.x * 0.90, 700.0, 1440.0)
	var h := clampf(size.y * 0.92, 520.0, 920.0)
	return Rect2((size - Vector2(w, h)) * 0.5, Vector2(w, h))


func _ocean_rect() -> Rect2:
	var r := card_rect()
	return Rect2(r.position + Vector2(30, 102), Vector2(r.size.x - 60, r.size.y - 236))


func _close_center() -> Vector2:
	var r := card_rect()
	return Vector2(r.end.x - 52.0, r.position.y + 50.0)


func _world_to_map(world_xz: Vector2) -> Vector2:
	return _table.position + _table.to_screen(world_xz)


func island_screen_positions() -> Dictionary:
	var out := {}
	for isl in _islands:
		out[isl.id] = _world_to_map(isl.pos)
	return out


func _process(delta: float) -> void:
	_pulse_t += delta
	_open_age += delta
	_nav_cd = maxf(0.0, _nav_cd - delta)
	if _open_t < 1.0:
		_open_t = minf(1.0, _open_t + delta / 0.34)
	var sv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if sv.length() > 0.55 and _nav_cd <= 0.0:
		_step_selection(sv.normalized())
		_nav_cd = 0.24
	elif sv.length() < 0.25:
		_nav_cd = minf(_nav_cd, 0.04)
	_table.selected = _selected
	var k := UiTheme.ease_out_back(_open_t)
	_bg.modulate.a = clampf(_open_t * 1.8, 0.0, 1.0)
	for c: Control in [_table, _pins]:
		c.modulate.a = clampf(_open_t * 2.4 - 0.6, 0.0, 1.0)
		c.pivot_offset = size * 0.5 - c.position
		c.scale = Vector2.ONE * lerpf(0.80, 1.0, k)
	_pins.queue_redraw()
	# (The page stands still: it's only drawn again when something on it changes.)
	var look := hash([_open_t, _selected, UiStage.version, UiPuff.version, Game.gamepad_mode, size])
	if look != _look:
		_look = look
		queue_redraw()


func _cycle_selection(step: int) -> void:
	if _islands.is_empty():
		return
	var cur := 0
	for i in _islands.size():
		if _islands[i].id == _selected:
			cur = i
			break
	var nxt := (cur + step + _islands.size()) % _islands.size()
	_selected = _islands[nxt].id
	Sfx.play("click", null, 1.2)
	queue_redraw()


func _step_selection(dir: Vector2) -> void:
	if _islands.size() <= 1 or dir.length_squared() < 0.01:
		return
	var d_n := dir.normalized()
	var cur_p := _world_to_map(Vector2.ZERO)
	for isl in _islands:
		if isl.id == _selected:
			cur_p = _world_to_map(isl.pos)
			break
	var best_id := ""
	var best_score := INF
	for isl in _islands:
		if isl.id == _selected:
			continue
		var delta_p := _world_to_map(isl.pos) - cur_p
		var dist := delta_p.length()
		if dist < 4.0:
			continue
		if delta_p.normalized().dot(d_n) <= 0.35:
			continue
		var proj := delta_p.dot(d_n)
		var perp := absf(delta_p.cross(d_n))
		var score := proj + perp * 2.2
		if score < best_score:
			best_score = score
			best_id = isl.id
	if best_id != "":
		_selected = best_id
		Sfx.play("click", null, 1.2)
		queue_redraw()
	else:
		_cycle_selection(1 if (d_n.x + d_n.y) >= 0.0 else -1)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_B:
				Sfx.play("click")
				closed.emit()
				get_viewport().set_input_as_handled()
			JOY_BUTTON_START:
				if _open_age > 0.12:
					Sfx.play("click")
					closed.emit()
					get_viewport().set_input_as_handled()
			JOY_BUTTON_Y:
				if _has_book():
					book_wanted.emit(_selected)
					get_viewport().set_input_as_handled()
			JOY_BUTTON_DPAD_UP:
				_step_selection(Vector2.UP)
				get_viewport().set_input_as_handled()
			JOY_BUTTON_DPAD_DOWN:
				_step_selection(Vector2.DOWN)
				get_viewport().set_input_as_handled()
			JOY_BUTTON_DPAD_LEFT:
				_step_selection(Vector2.LEFT)
				get_viewport().set_input_as_handled()
			JOY_BUTTON_DPAD_RIGHT:
				_step_selection(Vector2.RIGHT)
				get_viewport().set_input_as_handled()
			JOY_BUTTON_LEFT_SHOULDER:
				_cycle_selection(-1)
				get_viewport().set_input_as_handled()
			JOY_BUTTON_RIGHT_SHOULDER:
				_cycle_selection(1)
				get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				Sfx.play("click")
				closed.emit()
				get_viewport().set_input_as_handled()
			KEY_I:
				if _open_age > 0.12:
					Sfx.play("click")
					closed.emit()
					get_viewport().set_input_as_handled()
			KEY_C:
				if _has_book():
					book_wanted.emit(_selected)
					get_viewport().set_input_as_handled()
			KEY_LEFT, KEY_A:
				_step_selection(Vector2.LEFT)
				get_viewport().set_input_as_handled()
			KEY_RIGHT, KEY_D:
				_step_selection(Vector2.RIGHT)
				get_viewport().set_input_as_handled()
			KEY_UP, KEY_W:
				_step_selection(Vector2.UP)
				get_viewport().set_input_as_handled()
			KEY_DOWN, KEY_S:
				_step_selection(Vector2.DOWN)
				get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var pos := Vector2.INF
	if event is InputEventScreenTouch and event.pressed:
		pos = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
	if pos == Vector2.INF:
		return
	accept_event()
	if pos.distance_to(_close_center()) <= 44.0 or not card_rect().has_point(pos):
		Sfx.play("click")
		closed.emit()
		return
	if _has_book():
		if _info_paw.size.x > 0.0 and _info_paw.grow(6.0).has_point(pos):
			book_wanted.emit(_selected)
			return
		for isl in _islands:
			var visited: bool = isl.id == "home_meadow" or Game.has_flag("visited_" + str(isl.id))
			if visited and _paw_rect(isl).grow(8.0).has_point(pos - _pins.position):
				book_wanted.emit(isl.id)
				return
	for isl in _islands:
		var sp := _world_to_map(isl.pos) - Vector2(0, 14)
		if pos.distance_to(sp) <= 64.0:
			_selected = isl.id
			Sfx.play("click", null, 1.2)
			queue_redraw()
			return


func _draw() -> void:
	var k := UiTheme.ease_out_back(_open_t)
	var cr := card_rect()
	var center := cr.get_center()
	draw_set_transform_matrix(Transform2D(0.0, center) * Transform2D(0.0, Vector2.ONE * lerpf(0.80, 1.0, k), 0.0, Vector2.ZERO) * Transform2D(0.0, -center))
	var rim := Color(0.36, 0.72, 0.98)
	UiTheme.draw_story_rect(self, cr, Color(1.0, 0.98, 0.95), rim, 42, 14.0, {
		"border_w": 5, "shadow": 30, "stitch": Color(rim, 0.45), "stitch_inset": 12.0, "dots": Color(rim, 0.07)})
	UiTheme.draw_puffy(self, cr.position + Vector2(42, 70), "Whisker Isles", HORIZONTAL_ALIGNMENT_LEFT, -1, 54, Color(0.32, 0.74, 1.0), Color(0.06, 0.26, 0.58), {"sticker": true})

	# What she's collected so far, as three fat counters.
	var rescue_cnt := 0
	for bid in RescueKitten.BADGE_ORDER:
		if Game.badges.has(bid):
			rescue_cnt += 1
	var cw := 176.0
	var x := cr.end.x - 104.0 - cw * 3.0 - 24.0
	var counters := [["yarn", "%d/45" % Game.yarn, Color(1.0, 0.86, 0.50), Color(0.58, 0.30, 0.04)],
		["heart", "%d/%d" % [rescue_cnt, RescueKitten.BADGE_ORDER.size()], Color(1.0, 0.72, 0.80), Color(0.58, 0.12, 0.30)],
		["trophy", "%d/9" % RaceDefs.total_medals(), Color(0.78, 0.86, 1.0), Color(0.14, 0.26, 0.60)]]
	for i in 3:
		var it: Array = counters[i]
		KidUi.draw_counter_pill(self, Rect2(Vector2(x + float(i) * (cw + 12.0), cr.position.y + 24.0), Vector2(cw, 58.0)), it[0], it[1], it[2], it[3])

	UiTheme.draw_close(self, _close_center(), 32.0)
	if Game.gamepad_mode:
		UiTheme.draw_pad_badge(self, _close_center() + Vector2(24, 24), "B", 15.0)

	# The tray the sea sits in.
	var oc := _ocean_rect()
	UiTheme.draw_story_rect(self, oc, Color(0.10, 0.44, 0.84), Color(1.0, 1.0, 1.0), 40, 6.0, {"border_w": 7, "shadow": 14, "sheen": 0.0})
	_draw_info(cr, oc)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Everything pinned onto the sea, in the table's own coordinates.
func _draw_pins() -> void:
	var fb := UiTheme.font_bold()
	var hub := _table.to_screen(Vector2.ZERO)
	for isl in _islands:
		if isl.id == "home_meadow":
			continue
		# Dotted sea lanes, bright once she's been there.
		var to := _table.to_screen(isl.pos)
		var visited := Game.has_flag("visited_" + str(isl.id))
		var n := int(hub.distance_to(to) / 20.0)
		for k in range(4, n - 2):
			var u := (float(k) + fposmod(_pulse_t * 0.7, 1.0)) / float(n)
			UiTheme.draw_disc(_pins, hub.lerp(to, u), 3.8 if visited else 2.6, Color(1.0, 0.95, 0.70, 0.95) if visited else Color(1, 1, 1, 0.38))
	# Nearest last, so their signs overlap the ones behind.
	var order := _islands.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.pos.y) < float(b.pos.y))
	for isl in order:
		var id: String = isl.id
		var sp := _table.to_screen((isl.pos as Vector2) + Vector2(0, float(isl.radius) * MapTable.PLUMP * 0.92))
		var visited := id == "home_meadow" or Game.has_flag("visited_" + id)
		var locked := id == "sky_castle" and not visited and Game.yarn < Cannon.SKY_GATE
		var sel := id == _selected
		var col: Color = BIOME_COLORS.get(id, Color(0.6, 0.85, 0.5))
		var title: String = TITLES.get(id, id)
		var fs := 23 if sel else 19
		var tw := fb.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var y := sp.y + 18.0
		var face := col.lerp(Color.WHITE, 0.55) if sel else Color.WHITE
		UiTheme.draw_puffy(_pins, Vector2(sp.x - tw * 0.5, y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, face if not locked else Color(0.82, 0.86, 0.96), Color(0.06, 0.18, 0.44), {"sticker": sel})
		# Her yarn there, as five beads under the name.
		var got := Game.island_yarn(id)
		for k in (5 if visited else 0):
			var bp := Vector2(sp.x + (float(k) - 2.0) * 17.0, y + 19.0)
			UiTheme.draw_disc(_pins, bp + Vector2(0, 1.5), 7.0, Color(0.04, 0.10, 0.30, 0.55))
			if k < got:
				UiTheme.draw_gloss_circle(_pins, bp, 6.5, UiTheme.GOLD, Color.WHITE, false, 0.0, 1.0)
			else:
				UiTheme.draw_disc(_pins, bp, 4.6, Color(1, 1, 1, 0.42))
		# How many of its critters she has found (tap it to open the book there).
		if _has_book() and visited:
			_draw_paw_counter(_pins, _paw_rect(isl), id)
		# A kitten still to rescue, a race medal won.
		if RescueKitten.CATALOG.has(id) and not Game.rescued.has(RescueKitten.CATALOG[id].id):
			KidUi.draw_icon(_pins, "heart", Vector2(sp.x + tw * 0.5 + 20.0, y - 8.0 + sin(_pulse_t * 4.0 + sp.x) * 2.0), 14.0, UiTheme.CORAL)
		var medal := RaceDefs.medal_for(id)
		if medal > 0:
			RaceUiArt.draw_medal(_pins, Vector2(sp.x - tw * 0.5 - 24.0, y - 6.0), 18.0, medal, _pulse_t)


## The Critter Book is there once she has found her first critter.
func _has_book() -> bool:
	return not Game.critters.is_empty()


## An island's paw counter, under its name and yarn, in the pins' own coordinates.
func _paw_rect(isl: Dictionary) -> Rect2:
	var sp := _table.to_screen((isl.pos as Vector2) + Vector2(0, float(isl.radius) * MapTable.PLUMP * 0.92))
	return Rect2(sp + Vector2(-46.0, 50.0), Vector2(92.0, 32.0))


func _draw_paw_counter(canvas: CanvasItem, r: Rect2, id: String) -> void:
	var n := Game.critter_count(id)
	var done := n.y > 0 and n.x >= n.y
	var fill := UiTheme.GOLD if done else Color(1.0, 0.97, 0.92, 0.95)
	var ink := Color.WHITE if done else Color(0.52, 0.26, 0.08)
	UiTheme.draw_story_rect(canvas, r, fill, Color.WHITE, int(r.size.y * 0.5), 4.0, {"border_w": 3, "shadow": 6})
	KidUi.draw_icon(canvas, "paw", r.position + Vector2(r.size.y * 0.56, r.size.y * 0.46), r.size.y * 0.32, Color.WHITE if done else Color(0.94, 0.56, 0.30))
	canvas.draw_string(UiTheme.font_bold(), Vector2(r.position.x + r.size.y * 0.95, r.position.y + r.size.y * 0.68), "%d/%d" % [n.x, n.y], HORIZONTAL_ALIGNMENT_CENTER, r.size.x - r.size.y * 1.1, int(r.size.y * 0.56), ink)


## The chosen island: its landmark and name, her yarn there, whether its kitten is
## rescued, and its race with her medal.
func _draw_info(cr: Rect2, oc: Rect2) -> void:
	var col: Color = BIOME_COLORS.get(_selected, UiTheme.MINT)
	var r := Rect2(Vector2(cr.position.x + 30, oc.end.y + 16), Vector2(cr.size.x - 60, 96))
	UiTheme.draw_story_rect(self, r, col.lerp(Color.WHITE, 0.72), Color.WHITE, 32, 8.0, {"border_w": 5, "shadow": 10, "lip": col.darkened(0.12)})
	var cy := r.position.y + 44.0
	UiTheme.draw_gloss_circle(self, Vector2(r.position.x + 56.0, cy), 33.0, col, Color.WHITE)
	KidUi.draw_icon(self, _selected, Vector2(r.position.x + 56.0, cy), 21.0, col.lerp(Color.WHITE, 0.82))

	# From the right: race, kitten, yarn. The name gets what's left.
	var x := r.end.x - 18.0
	if RaceDefs.has_course(_selected):
		var rc := RaceDefs.get_course(_selected)
		var acc: Color = rc.accent
		var pr := Rect2(Vector2(x - 372.0, r.position.y + 12.0), Vector2(372.0, 66.0))
		UiTheme.draw_story_rect(self, pr, acc, Color.WHITE, 28, 6.0, {"border_w": 4, "shadow": 8})
		var t := UiStage.shot("course:" + _selected)
		if t:
			draw_texture_rect(t, Rect2(pr.position + Vector2(6, -24), Vector2(96, 96)), false)
		var title := str(rc.event_title)
		UiTheme.draw_puffy(self, pr.position + Vector2(108, 39), title, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.fit_size(title, 25, 200.0), Color.WHITE, acc.darkened(0.58), {"shadow": 0.1})
		RaceUiArt.draw_medal(self, pr.position + Vector2(336, 31), 25.0, RaceDefs.medal_for(_selected), 0.0)
		x = pr.position.x - 14.0
	if RescueKitten.CATALOG.has(_selected):
		var saved := Game.rescued.has(RescueKitten.CATALOG[_selected].id)
		var kr := Rect2(Vector2(x - 118.0, r.position.y + 14.0), Vector2(118.0, 62.0))
		UiTheme.draw_story_rect(self, kr, UiTheme.MINT.lerp(Color.WHITE, 0.35) if saved else Color(1.0, 0.72, 0.80), Color.WHITE, 28, 7.0, {"border_w": 4, "shadow": 8})
		KidUi.draw_icon(self, "cat", kr.position + Vector2(38, 27), 21.0, Color.WHITE if saved else Color(1.0, 0.92, 0.94))
		if saved:
			KidUi.draw_icon(self, "check", kr.position + Vector2(84, 27), 15.0, Color.WHITE)
		else:
			KidUi.draw_icon(self, "heart", kr.position + Vector2(84, 27), 15.0, UiTheme.CORAL)
		x = kr.position.x - 14.0
	var yr := Rect2(Vector2(x - 144.0, r.position.y + 14.0), Vector2(144.0, 62.0))
	KidUi.draw_counter_pill(self, yr, "yarn", "%d/5" % Game.island_yarn(_selected), Color(1.0, 0.86, 0.50), Color(0.58, 0.30, 0.04), 30)
	var left := yr.position.x
	_info_paw = Rect2()
	if _has_book():
		var n := Game.critter_count(_selected)
		_info_paw = Rect2(Vector2(yr.position.x - 14.0 - 150.0, yr.position.y), Vector2(150.0, 62.0))
		var done := n.y > 0 and n.x >= n.y
		KidUi.draw_counter_pill(self, _info_paw, "paw", "%d/%d" % [n.x, n.y], UiTheme.GOLD if done else Color(1.0, 0.76, 0.56), Color(0.56, 0.26, 0.06), 28)
		if Game.gamepad_mode:
			UiTheme.draw_pad_badge(self, _info_paw.position + Vector2(_info_paw.size.x - 8.0, 6.0), "Y", 14.0)
		left = _info_paw.position.x
	var room := left - r.position.x - 118.0
	var name := str(TITLES.get(_selected, "Home Meadow"))
	var fs := UiTheme.fit_size(name, 40, room)
	UiTheme.draw_puffy(self, Vector2(r.position.x + 104.0, cy + fs * 0.36), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.lerp(Color.WHITE, 0.15), col.darkened(0.66), {"sticker": true, "shadow": 0.1})

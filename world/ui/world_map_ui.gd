class_name WorldMapUI
extends Control
## Interactive Archipelago Map: a toy sea in a tray (MapTable) with all 9 Whisker
## Isles as little 3D models and her own kitten standing where she is. Names,
## Golden Yarn counts, race medals and rescue hearts are pinned on top; tap an
## island (or steer to it) to see what's there.

signal closed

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

const REWARDS := {
	"home_meadow": "Home Hub · Cottage, Park & Cat School",
	"beach_bay": "Reward: Sea Turtle Ride",
	"mushroom_forest": "Reward: Seahorse Ride",
	"candy_clouds": "Reward: Pounce Dash",
	"snowy_peaks": "Reward: Leaf Glide & Orca",
	"wizards_tower": "Reward: Wizard Outfit Obby",
	"fairy_ballet": "Reward: Fairy Flutter",
	"jungle_forest": "Reward: Jungle Temple & Zip Line",
	"sky_castle": "Finale: Golden Crown (20 Yarn)",
}

var _open_t := 0.0
var _pulse_t := 0.0
var _nav_cd := 0.0
var _open_age := 0.0
var _selected := ""
var _islands: Array[Dictionary] = []   # [{id, pos: Vector2, radius: float}]
var _table: MapTable
var _pins: Control
var _bg: ColorRect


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
		["medal1", "%d/9" % RaceDefs.total_medals(), Color(0.78, 0.86, 1.0), Color(0.14, 0.26, 0.60)]]
	for i in 3:
		var it: Array = counters[i]
		var r := Rect2(Vector2(x + float(i) * (cw + 12.0), cr.position.y + 24.0), Vector2(cw, 58.0))
		UiTheme.draw_story_rect(self, r, it[2], Color.WHITE, 28, 7.0, {"border_w": 4, "shadow": 8})
		var ic := r.position + Vector2(38, 25)
		if str(it[0]) == "heart":
			_heart(self, ic, 19.0)
		else:
			var t := UiStage.shot(str(it[0]))
			if t:
				draw_texture_rect(t, Rect2(ic - Vector2(27, 27), Vector2(54, 54)), false)
		UiTheme.draw_puffy(self, r.position + Vector2(70, 36), str(it[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 29, Color.WHITE, it[3])

	UiTheme.draw_close(self, _close_center(), 32.0)
	if Game.gamepad_mode:
		UiTheme.draw_pad_badge(self, _close_center() + Vector2(24, 24), "B", 15.0)

	# The tray the sea sits in.
	var oc := _ocean_rect()
	UiTheme.draw_story_rect(self, oc, Color(0.10, 0.44, 0.84), Color(1.0, 1.0, 1.0), 40, 6.0, {"border_w": 7, "shadow": 14, "sheen": 0.0})
	_draw_info(cr, oc)
	draw_set_transform_matrix(Transform2D.IDENTITY)


static func _heart(ci: CanvasItem, c: Vector2, r: float) -> void:
	for k in 2:
		var off := Vector2(0, r * 0.18) if k == 0 else Vector2.ZERO
		var col := Color(0.62, 0.10, 0.28) if k == 0 else Color(0.98, 0.36, 0.52)
		ci.draw_circle(c + off + Vector2(-r * 0.46, -r * 0.28), r * 0.55, col, true, -1.0, true)
		ci.draw_circle(c + off + Vector2(r * 0.46, -r * 0.28), r * 0.55, col, true, -1.0, true)
		ci.draw_colored_polygon(PackedVector2Array([c + off + Vector2(-r * 0.98, -r * 0.08), c + off + Vector2(0, -r * 0.5), c + off + Vector2(r * 0.98, -r * 0.08), c + off + Vector2(0, r * 0.98)]), col)
	ci.draw_circle(c + Vector2(-r * 0.50, -r * 0.40), r * 0.18, Color(1, 1, 1, 0.85), true, -1.0, true)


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
			_pins.draw_circle(hub.lerp(to, u), 3.6 if visited else 2.4, Color(1.0, 0.95, 0.70, 0.95) if visited else Color(1, 1, 1, 0.38), true, -1.0, true)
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
			_pins.draw_circle(bp + Vector2(0, 1.5), 7.0, Color(0.04, 0.10, 0.30, 0.55), true, -1.0, true)
			if k < got:
				UiTheme.draw_gloss_circle(_pins, bp, 6.5, UiTheme.GOLD, Color.WHITE, false, 0.0, 1.0)
			else:
				_pins.draw_circle(bp, 4.6, Color(1, 1, 1, 0.42), true, -1.0, true)
		# A kitten still to rescue, a race medal won.
		if RescueKitten.CATALOG.has(id) and not Game.rescued.has(RescueKitten.CATALOG[id].id):
			_heart(_pins, Vector2(sp.x + tw * 0.5 + 19.0, y - 8.0 + sin(_pulse_t * 4.0 + sp.x) * 2.0), 12.0)
		var medal := RaceDefs.medal_for(id)
		if medal > 0:
			RaceUiArt.draw_medal(_pins, Vector2(sp.x - tw * 0.5 - 24.0, y - 6.0), 18.0, medal, _pulse_t)


func _draw_info(cr: Rect2, oc: Rect2) -> void:
	var fb := UiTheme.font_bold()
	var col: Color = BIOME_COLORS.get(_selected, UiTheme.MINT)
	var r := Rect2(Vector2(cr.position.x + 30, oc.end.y + 16), Vector2(cr.size.x - 60, 96))
	UiTheme.draw_story_rect(self, r, col.lerp(Color.WHITE, 0.72), Color.WHITE, 32, 8.0, {"border_w": 5, "shadow": 10, "lip": col.darkened(0.12)})
	UiTheme.draw_puffy(self, r.position + Vector2(30, 46), TITLES.get(_selected, "Home Meadow"), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, col.lerp(Color.WHITE, 0.15), col.darkened(0.66), {"sticker": true, "shadow": 0.1})
	var note: String = REWARDS.get(_selected, "")
	if RescueKitten.CATALOG.has(_selected):
		var rk: Dictionary = RescueKitten.CATALOG[_selected]
		note += "   ·   %s rescued!" % rk.name if Game.rescued.has(rk.id) else "   ·   Find %s!" % rk.name
	draw_string(fb, r.position + Vector2(30, 74), note, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 470.0, 18, col.darkened(0.70))
	if not RaceDefs.has_course(_selected):
		return
	# The island's race: its little 3D model, name and best result.
	var rc := RaceDefs.get_course(_selected)
	var acc: Color = rc.accent
	var sm := RaceDefs.medal_for(_selected)
	var pr := Rect2(Vector2(r.end.x - 420.0, r.position.y + 12.0), Vector2(402.0, 66.0))
	UiTheme.draw_story_rect(self, pr, acc, Color.WHITE, 28, 6.0, {"border_w": 4, "shadow": 8})
	var t := UiStage.shot("course:" + _selected)
	if t:
		draw_texture_rect(t, Rect2(pr.position + Vector2(8, -22), Vector2(92, 92)), false)
	var name := str(rc.event_title)
	var fs := 22
	var tw := fb.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if tw > 226.0:
		fs = int(fs * 226.0 / tw)
	UiTheme.draw_puffy(self, pr.position + Vector2(108, 30), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE, acc.darkened(0.58), {"shadow": 0.1})
	var best := RaceDefs.best_record(_selected)
	draw_string(fb, pr.position + Vector2(108, 51), "Best " + RaceDefs.format_record(_selected, best) if best > 0.0 else "Race at the arch!", HORIZONTAL_ALIGNMENT_LEFT, 230.0, 16, acc.darkened(0.62))
	RaceUiArt.draw_medal(self, pr.position + Vector2(364, 31), 24.0, sm, _pulse_t)

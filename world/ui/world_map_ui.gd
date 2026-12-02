class_name WorldMapUI
extends Control
## Interactive Archipelago Map showing all 9 Whisker Isles auto-fitted inside a
## storybook nautical glass frame, with live player position/facing arrow,
## Golden Yarn counts, rescue heart markers, and tap-to-inspect details.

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


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_selected = Game.current_island if TITLES.has(Game.current_island) else "home_meadow"
	_collect_islands()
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
	var w := clampf(size.x * 0.74, 680.0, 1080.0)
	var h := clampf(size.y * 0.80, 500.0, 740.0)
	return Rect2((size - Vector2(w, h)) * 0.5, Vector2(w, h))


func _ocean_rect() -> Rect2:
	var r := card_rect()
	return Rect2(r.position + Vector2(24, 80), Vector2(r.size.x - 48, r.size.y - 168))


func _close_center() -> Vector2:
	var r := card_rect()
	return Vector2(r.end.x - 42.0, r.position.y + 42.0)


func _world_to_map(world_xz: Vector2) -> Vector2:
	var oc := _ocean_rect()
	var min_v := Vector2(-60, -60)
	var max_v := Vector2(60, 60)
	for isl in _islands:
		var p: Vector2 = isl.pos
		var rad: float = isl.radius
		min_v.x = minf(min_v.x, p.x - rad)
		min_v.y = minf(min_v.y, p.y - rad)
		max_v.x = maxf(max_v.x, p.x + rad)
		max_v.y = maxf(max_v.y, p.y + rad)
	var span := (max_v - min_v).max(Vector2(200.0, 200.0))
	var pad := Vector2(56.0, 44.0)
	var avail := (oc.size - pad * 2.0).max(Vector2(100.0, 100.0))
	var sc := minf(avail.x / span.x, avail.y / span.y)
	var mid_w := (min_v + max_v) * 0.5
	return oc.get_center() + (world_xz - mid_w) * sc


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
		_open_t = minf(1.0, _open_t + delta / 0.24)
	var sv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if sv.length() > 0.55 and _nav_cd <= 0.0:
		_step_selection(sv.normalized())
		_nav_cd = 0.24
	elif sv.length() < 0.25:
		_nav_cd = minf(_nav_cd, 0.04)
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
	if pos.distance_to(_close_center()) <= 36.0 or not card_rect().has_point(pos):
		Sfx.play("click")
		closed.emit()
		return
	for isl in _islands:
		var sp := _world_to_map(isl.pos)
		if pos.distance_to(sp) <= 46.0:
			_selected = isl.id
			Sfx.play("click", null, 1.2)
			queue_redraw()
			return


## A soft wobbly island outline (stable per island).
func _blob(c: Vector2, r: float, seed_v: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		var w := 1.0 + 0.09 * sin(a * 3.0 + seed_v * 5.0) + 0.06 * sin(a * 5.0 + seed_v * 11.0)
		pts.append(c + Vector2(cos(a), sin(a)) * r * w)
	return pts


## Little drifting wave marks across the map ocean.
func _draw_waves(oc: Rect2) -> void:
	var col := Color(1, 1, 1, 0.16)
	var rows := 7
	var per_row := 9
	for j in rows:
		var y := oc.position.y + (j + 0.5) * oc.size.y / rows
		for i in per_row:
			var x := oc.position.x + fposmod((i + (j % 2) * 0.5) * oc.size.x / per_row + _pulse_t * (6.0 + j), oc.size.x)
			var c := Vector2(x, y + sin(_pulse_t * 1.3 + i + j) * 2.0)
			if c.x < oc.position.x + 14.0 or c.x > oc.end.x - 14.0:
				continue
			draw_arc(c + Vector2(-6, 0), 6.0, PI * 1.15, PI * 1.85, 6, col, 2.0, true)
			draw_arc(c + Vector2(6, 0), 6.0, PI * 1.15, PI * 1.85, 6, col, 2.0, true)


func _draw() -> void:
	var k := UiTheme.ease_out_back(_open_t)
	var alpha := clampf(_open_t * 1.4, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.10, 0.20, 0.48 * alpha))

	var cr := card_rect()
	var center := cr.get_center()
	draw_set_transform(center, 0.0, Vector2.ONE * lerpf(0.86, 1.0, k))
	draw_set_transform_matrix(Transform2D(0.0, center) * Transform2D(0.0, Vector2.ONE * lerpf(0.86, 1.0, k), 0.0, Vector2.ZERO) * Transform2D(0.0, -center))

	UiTheme.draw_story_rect(self, cr, Color(1.0, 0.98, 0.95), Color(0.42, 0.78, 0.98), 32, 10.0, {
		"border_w": 4, "shadow": 22, "stitch": Color(0.42, 0.78, 0.98, 0.45), "stitch_inset": 10.0})

	var fb := UiTheme.font_bold()
	# Header: short title + 3 chunky icon+number counter pills + round coral X!
	draw_string(fb, cr.position + Vector2(28, 52), "Whisker Isles", HORIZONTAL_ALIGNMENT_LEFT, 260, 32, UiTheme.INK)
	var rescue_cnt := 0
	for bid in RescueKitten.BADGE_ORDER:
		if Game.badges.has(bid):
			rescue_cnt += 1
	var py := cr.position.y + 18.0
	var pw_s := 124.0
	var px0 := cr.end.x - 86.0 - (pw_s * 3.0 + 20.0)
	KidUi.draw_counter_pill(self, Rect2(Vector2(px0, py), Vector2(pw_s, 46.0)), "yarn", "%d/45" % Game.yarn,
		Color(1.0, 0.93, 0.70), RaceUiArt.GOLD_MID, 19, RaceUiArt.GOLD_MID)
	KidUi.draw_counter_pill(self, Rect2(Vector2(px0 + pw_s + 10.0, py), Vector2(pw_s, 46.0)), "heart", "%d/%d" % [rescue_cnt, RescueKitten.BADGE_ORDER.size()],
		Color(1.0, 0.90, 0.93), UiTheme.CORAL, 19, UiTheme.CORAL)
	KidUi.draw_counter_pill(self, Rect2(Vector2(px0 + (pw_s + 10.0) * 2.0, py), Vector2(pw_s, 46.0)), "trophy", "%d/9" % RaceDefs.total_medals(),
		Color(0.93, 0.90, 1.0), UiTheme.LAVENDER, 19, RaceUiArt.GOLD_MID)

	# Close button.
	var cc := _close_center()
	KidUi.draw_close_x_circle(self, cc, 28.0)
	if Game.gamepad_mode:
		var bc := cc + Vector2(20, 20)
		draw_circle(bc, 12.0, Color(0.94, 0.30, 0.34))
		draw_arc(bc, 12.0, 0.0, TAU, 18, Color.WHITE, 2.0, true)
		draw_string(fb, bc + Vector2(-12, 5), "B", HORIZONTAL_ALIGNMENT_CENTER, 24, 14, Color.WHITE)

	# Ocean panel: a sunlit gradient with slowly drifting wave marks.
	var oc := _ocean_rect()
	UiTheme.draw_glass_rect(self, oc, Color(0.14, 0.52, 0.80, 0.96), Color(0.68, 0.90, 1.0, 0.9), 22, 6, 3)
	var inner := oc.grow(-4.0)
	draw_polygon(PackedVector2Array([inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)]),
		PackedColorArray([Color(0.30, 0.72, 0.95, 0.55), Color(0.30, 0.72, 0.95, 0.55), Color(0.06, 0.34, 0.66, 0.35), Color(0.06, 0.34, 0.66, 0.35)]))
	_draw_waves(inner)
	# Subtle concentric water ripples around hub.
	var hub_p := _world_to_map(Vector2.ZERO)
	for ring_r in [75.0, 145.0, 220.0]:
		draw_arc(hub_p, ring_r, 0.0, TAU, 56, Color(1, 1, 1, 0.09), 2.0, true)

	# Sea lanes from Home Meadow to each outer island.
	for isl in _islands:
		if isl.id == "home_meadow":
			continue
		var sp := _world_to_map(isl.pos)
		var visited := Game.has_flag("visited_" + str(isl.id))
		var line_col := Color(1.0, 0.96, 0.78, 0.55) if visited else Color(1.0, 1.0, 1.0, 0.20)
		draw_dashed_line(hub_p, sp, line_col, 2.5, 9.0)

	# Compass rose in top-right corner of the ocean.
	var comp := Vector2(oc.end.x - 42, oc.position.y + 42)
	draw_circle(comp, 22.0, Color(0.08, 0.24, 0.42, 0.45))
	draw_arc(comp, 22.0, 0.0, TAU, 28, Color(1, 1, 1, 0.5), 2.0, true)
	draw_string(fb, comp + Vector2(-10, -24), "N", HORIZONTAL_ALIGNMENT_CENTER, 20, 15, Color(1, 0.95, 0.75))
	draw_colored_polygon(PackedVector2Array([comp + Vector2(0, -16), comp + Vector2(5, 0), comp + Vector2(-5, 0)]), Color(1.0, 0.52, 0.52))
	draw_colored_polygon(PackedVector2Array([comp + Vector2(0, 16), comp + Vector2(5, 0), comp + Vector2(-5, 0)]), Color(0.95, 0.97, 1.0))

	# Draw each of the 9 islands.
	for isl in _islands:
		var id: String = isl.id
		var sp := _world_to_map(isl.pos)
		var is_hub := id == "home_meadow"
		var visited := is_hub or Game.has_flag("visited_" + id)
		var sky_locked := id == "sky_castle" and not visited and Game.yarn < Cannon.SKY_GATE
		var sel := id == _selected
		var r := 31.0 if is_hub else 26.0
		var col: Color = BIOME_COLORS.get(id, Color(0.6, 0.85, 0.5))

		# Island blob: turquoise shallows, sandy beach, biome-coloured land.
		var seed_v := float(absi(id.hash()) % 1000) * 0.0137
		draw_colored_polygon(_blob(sp, r + 10.0, seed_v), Color(0.36, 0.92, 0.92, 0.32 if not sel else 0.55))
		if sel:
			var ring := _blob(sp, r + 13.0 + sin(_pulse_t * 5.0) * 2.0, seed_v)
			ring.append(ring[0])
			draw_polyline(ring, UiTheme.GOLD, 3.5, true)
		var beach := _blob(sp, r + 3.5, seed_v)
		draw_colored_polygon(beach, Color(0.98, 0.90, 0.68))
		var land_col := col.darkened(0.25) if sky_locked else col
		draw_colored_polygon(_blob(sp, r - 0.5, seed_v + 1.7), land_col)
		# A soft highlight makes the land read as a little hill.
		draw_colored_polygon(_blob(sp + Vector2(-r * 0.2, -r * 0.25), r * 0.45, seed_v + 3.1), Color(1, 1, 1, 0.18))
		beach.append(beach[0])
		draw_polyline(beach, Color.WHITE if visited else Color(1, 1, 1, 0.55), 2.5, true)

		# Center yarn count inside island circle.
		var y_cnt := Game.island_yarn(id)
		var center_txt := "★" if y_cnt >= 5 else str(y_cnt)
		var txt_col := Color(0.24, 0.16, 0.06) if col.get_luminance() > 0.62 else Color.WHITE
		draw_string(fb, sp + Vector2(-18, 8), center_txt, HORIZONTAL_ALIGNMENT_CENTER, 36, 21, txt_col)

		# Heart badge if hidden kitten still waiting for rescue.
		if RescueKitten.CATALOG.has(id):
			var rk_id: String = RescueKitten.CATALOG[id].id
			if not Game.rescued.has(rk_id):
				var hp := sp + Vector2(r + 2.0, -r + 2.0)
				draw_circle(hp, 8.5, UiTheme.CORAL)
				draw_arc(hp, 8.5, 0.0, TAU, 16, Color.WHITE, 1.8, true)

		# Paw Prix Race Medal pin at top-left of island blob!
		var medal := RaceDefs.medal_for(id)
		if medal > 0:
			var mp := sp + Vector2(-r - 2.0, -r + 2.0)
			RaceUiArt.draw_medal(self, mp, 11.5, medal, _pulse_t)

		# Island title label below.
		var title: String = TITLES.get(id, id)
		var lbl_y := sp.y + r + 21.0
		draw_string(fb, Vector2(sp.x - 86, lbl_y + 1.5), title, HORIZONTAL_ALIGNMENT_CENTER, 172, 15, Color(0.05, 0.14, 0.28, 0.8))
		draw_string(fb, Vector2(sp.x - 86, lbl_y), title, HORIZONTAL_ALIGNMENT_CENTER, 172, 15, Color.WHITE if not sky_locked else Color(0.85, 0.9, 1.0, 0.78))

	# Live pulsing Player Kitten marker.
	var player := get_tree().get_first_node_in_group("player") as KittenPlayer
	if player:
		var pp := _world_to_map(Vector2(player.global_position.x, player.global_position.z))
		var pr := 10.0 + sin(_pulse_t * 6.0) * 2.0
		draw_circle(pp, pr + 6.0, Color(1.0, 0.48, 0.62, 0.35))
		draw_circle(pp, pr, UiTheme.CORAL)
		draw_arc(pp, pr, 0.0, TAU, 24, Color.WHITE, 2.5, true)
		var fwd := player.facing()
		var dir2 := Vector2(fwd.x, fwd.z).normalized()
		var tip := pp + dir2 * (pr + 9.0)
		var side := Vector2(-dir2.y, dir2.x) * 5.0
		draw_colored_polygon(PackedVector2Array([tip, pp + dir2 * (pr - 1.0) + side, pp + dir2 * (pr - 1.0) - side]), Color.WHITE)

	# Bottom visual stamp dock for selected island (Zero prose sentences!).
	var info_r := Rect2(Vector2(cr.position.x + 24, oc.end.y + 14), Vector2(cr.size.x - 48, 60))
	UiTheme.draw_story_rect(self, info_r, Color(1.0, 1.0, 1.0, 0.96), Color(0.84, 0.78, 0.92), 20, 5.0, {"border_w": 2, "shadow": 5, "margin": 0.0})
	var icy := info_r.position.y + (info_r.size.y - 5.0) * 0.5
	var s_title: String = TITLES.get(_selected, "Home Meadow")
	var s_col: Color = BIOME_COLORS.get(_selected, UiTheme.MINT)
	UiTheme.draw_gloss_circle(self, Vector2(info_r.position.x + 32.0, icy), 18.0, s_col, Color.WHITE, false, 0.0, 2.0)
	KidUi.draw_icon(self, _selected, Vector2(info_r.position.x + 32.0, icy), 11.0, Color.WHITE)
	draw_string(fb, Vector2(info_r.position.x + 60.0, icy + 8.0), s_title, HORIZONTAL_ALIGNMENT_LEFT, 220.0, 22, UiTheme.INK)

	# Visual Yarn Pill + Rescue Stamp + Paw Prix Medal Pill!
	var rx := info_r.end.x - 14.0
	if RaceDefs.has_course(_selected):
		var rc := RaceDefs.get_course(_selected)
		var sm := RaceDefs.medal_for(_selected)
		var pw := 214.0
		rx -= pw
		var pr := Rect2(Vector2(rx, info_r.position.y + 7.0), Vector2(pw, 44.0))
		var pbg := Color(1.0, 0.94, 0.74) if sm > 0 else Color(0.95, 0.93, 0.99)
		var pbd := RaceUiArt.GOLD_MID if sm == 1 else (RaceUiArt.SILVER_MID if sm == 2 else (RaceUiArt.BRONZE_MID if sm == 3 else (rc.accent as Color)))
		UiTheme.draw_story_rect(self, pr, pbg, pbd, 20, 4.0, {"border_w": 2, "shadow": 4})
		RaceUiArt.draw_medal(self, pr.position + Vector2(24.0, 20.0), 13.0, sm, _pulse_t)
		draw_string(fb, pr.position + Vector2(44.0, 27.0), str(rc.event_title), HORIZONTAL_ALIGNMENT_LEFT, pw - 52.0, 15, UiTheme.INK)
		rx -= 12.0

	if RescueKitten.CATALOG.has(_selected):
		var rk_info: Dictionary = RescueKitten.CATALOG[_selected]
		var rescued := Game.rescued.has(rk_info.id)
		var rkw := 76.0
		rx -= rkw
		var rkr := Rect2(Vector2(rx, info_r.position.y + 7.0), Vector2(rkw, 44.0))
		UiTheme.draw_story_rect(self, rkr, UiTheme.MINT.lerp(Color.WHITE, 0.72) if rescued else Color(1.0, 0.90, 0.93),
			UiTheme.MINT if rescued else UiTheme.CORAL, 20, 4.0, {"border_w": 2, "shadow": 4})
		KidUi.draw_icon(self, "heart", Vector2(rkr.position.x + 24.0, rkr.position.y + 20.0), 11.0, UiTheme.MINT if rescued else UiTheme.CORAL)
		if rescued:
			KidUi.draw_icon(self, "check", Vector2(rkr.position.x + 52.0, rkr.position.y + 20.0), 10.0, UiTheme.MINT.darkened(0.25))
		else:
			draw_string(fb, Vector2(rkr.position.x + 40.0, rkr.position.y + 27.0), "?", HORIZONTAL_ALIGNMENT_CENTER, 24.0, 20, UiTheme.CORAL.darkened(0.2))
		rx -= 12.0

	var yw := 108.0
	rx -= yw
	KidUi.draw_counter_pill(self, Rect2(Vector2(rx, info_r.position.y + 7.0), Vector2(yw, 44.0)), "yarn", "%d/5" % Game.island_yarn(_selected),
		Color(1.0, 0.94, 0.72), RaceUiArt.GOLD_MID, 18, RaceUiArt.GOLD_MID)

	draw_set_transform_matrix(Transform2D.IDENTITY)

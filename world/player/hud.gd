class_name Hud
extends Control
## Coins and Golden Yarn counters (top left) and big pop-up icons for rewards.
## Everything is an icon plus a number, so it works before she can read.

var _coins: Label
var _yarn: Label
var _toast_icon := ""
var _toast_item: Dictionary = {}
var _toast_t := 0.0
var _toast_len := 2.2
var _toast_text := ""
## Toasts waiting their turn (a chest gives yarn and a gift at once).
var _queue: Array[Dictionary] = []
var _coin_bump := 0.0
var _yarn_bump := 0.0
var _xp_bump := 0.0
var _xp_shown := 0.0
var yarn_goal := 5
## Keyboard help card (computers only): shown at start, fades, H toggles it.
var _help_t := 0.0
var _help_on := false
const HELP_LINES := [
	["W A S D / arrows", "walk (away from the camera = forward)"],
	["Space", "jump"],
	["Right mouse drag  /  Q E", "turn the camera"],
	["R", "camera back behind her"],
	["Mouse wheel", "zoom"],
	["F", "do it! (swing, ride, open, lantern...)"],
	["M", "meow"],
	["G", "emote wheel"],
	["Tab / B", "wardrobe, any time"],
	["H", "show / hide this help"],
]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coins = _label(Vector2(96, 30))
	_yarn = _label(Vector2(96, 104))
	Game.coins_changed.connect(func(n: int) -> void:
		_coins.text = str(n)
		_coin_bump = 1.0)
	Game.yarn_changed.connect(func(_n: int) -> void:
		_update_yarn()
		_yarn_bump = 1.0)
	Game.island_changed.connect(func(_id: String) -> void: _update_yarn())
	Game.xp_changed.connect(func(_total: int, _lv: int, _in_l: int, _need: int) -> void:
		_xp_bump = 1.0
		queue_redraw())
	Game.toast.connect(func(icon: String, text: String) -> void:
		var dur := 3.0 if (icon.begins_with("ability_") or icon in ["badge", "level", "ride"]) else 2.2
		_push_toast({"icon": icon, "text": text, "len": dur}))
	Game.item_unlocked.connect(func(id: String) -> void:
		_push_toast({"icon": "gift", "item": OutfitCatalog.get_item(id), "len": 2.6}))
	_coins.text = str(Game.coins)
	_update_yarn()
	var pr := Game.xp_progress()
	_xp_shown = float(pr.x) / maxf(1.0, float(pr.y))
	if not OS.has_feature("mobile"):
		_help_on = true
		_help_t = 40.0


## Yarn found on the island she's on, out of its 5.
func _update_yarn() -> void:
	_yarn.text = "%d/%d" % [Game.island_yarn(Game.current_island), yarn_goal]


func _label(pos: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", 46)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color(0.25, 0.18, 0.35))
	l.add_theme_constant_override("outline_size", 12)
	add_child(l)
	return l


func _process(delta: float) -> void:
	if InputMap.has_action("help") and Input.is_action_just_pressed("help"):
		_help_on = not (_help_on and _help_t > 0.0)
		_help_t = 9999.0 if _help_on else 0.0
	var helping := _help_t > 0.0
	_help_t = maxf(0.0, _help_t - delta)
	if helping:
		queue_redraw()
	_coin_bump = maxf(0.0, _coin_bump - delta * 4.0)
	_yarn_bump = maxf(0.0, _yarn_bump - delta * 3.0)
	_xp_bump = maxf(0.0, _xp_bump - delta * 3.0)
	var pr := Game.xp_progress()
	var xp_target := float(pr.x) / maxf(1.0, float(pr.y))
	var xp_moving := absf(_xp_shown - xp_target) > 0.004
	_xp_shown = lerpf(_xp_shown, xp_target, 1.0 - exp(-delta * 8.0))
	var showing := _toast_t > 0.0
	_toast_t = maxf(0.0, _toast_t - delta)
	if _toast_t <= 0.0 and not _queue.is_empty():
		_show_toast(_queue.pop_front())
	# Only redraw while something is animating (saves battery when idle).
	if showing or _toast_t > 0.0 or _coin_bump > 0.0 or _yarn_bump > 0.0 or _xp_bump > 0.0 or xp_moving:
		queue_redraw()


func _push_toast(t: Dictionary) -> void:
	if _toast_t > 0.0:
		_queue.append(t)
	else:
		_show_toast(t)


func _show_toast(t: Dictionary) -> void:
	_toast_icon = t.icon
	_toast_item = t.get("item", {})
	_toast_text = t.get("text", "")
	_toast_len = t.len
	_toast_t = t.len


func _draw() -> void:
	draw_fish(Vector2(56, 60), 1.0 + _coin_bump * 0.3)
	draw_yarn(Vector2(56, 134), 1.0 + _yarn_bump * 0.4)
	_draw_xp_bar()
	if _help_t > 0.0 and not _wardrobe_open():
		_draw_help(clampf(_help_t / 1.5, 0.0, 1.0))
	if _toast_t > 0.0:
		var k := clampf(_toast_t / 0.3, 0.0, 1.0) * clampf((_toast_len - _toast_t) / 0.25, 0.0, 1.0)
		var s := 3.2 * (0.6 + 0.4 * k) + sin(_toast_t * 8.0) * 0.08
		var c := Vector2(size.x * 0.5, size.y * 0.3)
		draw_circle(c, 120.0 * k, Color(1, 1, 1, 0.35 * k))
		var font := get_theme_default_font()
		if _toast_icon == "yarn":
			draw_yarn(c, s)
		elif _toast_icon == "level":
			draw_circle(c, 96.0 * k, Color(1.0, 0.84, 0.28, 0.72 * k))
			_draw_star5(c, 58.0 * k, Color(1.0, 0.98, 0.85, k))
			draw_string(font, c + Vector2(-340, 144), _toast_text, HORIZONTAL_ALIGNMENT_CENTER, 680, 40, Color(1, 1, 1, k))
		elif _toast_icon == "badge":
			draw_circle(c, 98.0 * k, Color(0.98, 0.78, 0.25, 0.78 * k))
			draw_arc(c, 84.0 * k, 0, TAU, 36, Color(1.0, 0.96, 0.75, k), 7.0 * k, true)
			_draw_star5(c, 48.0 * k, Color(1.0, 0.45, 0.62, k))
			draw_string(font, c + Vector2(-360, 144), "Badge: " + _toast_text, HORIZONTAL_ALIGNMENT_CENTER, 720, 38, Color(1, 1, 1, k))
		elif _toast_icon == "ride":
			draw_circle(c, 95.0 * k, Color(0.32, 0.78, 0.96, 0.72 * k))
			draw_arc(c, 52.0 * k, PI * 0.1, PI * 0.9, 18, Color(1, 1, 1, k), 10.0 * k, true)
			draw_arc(c + Vector2(0, -16) * k, 36.0 * k, PI * 0.1, PI * 0.9, 16, Color(1, 1, 1, k), 8.0 * k, true)
			draw_string(font, c + Vector2(-340, 144), _toast_text, HORIZONTAL_ALIGNMENT_CENTER, 680, 38, Color(1, 1, 1, k))
		elif _toast_icon.begins_with("ability_"):
			# A new island ability: a golden badge with its picture.
			draw_circle(c, 95.0 * k, Color(1.0, 0.8, 0.35, 0.6 * k))
			_draw_ability(c, (0.6 + 0.4 * k) * 1.6, _toast_icon, Color(1, 1, 1, k))
			draw_string(font, c + Vector2(-300, 140), _toast_text, HORIZONTAL_ALIGNMENT_CENTER, 600, 40, Color(1, 1, 1, k))
		elif _toast_icon == "gift" and not _toast_item.is_empty():
			var rc: Color = OutfitCatalog.RARITY_COLORS[_toast_item.rarity]
			draw_circle(c, 95.0 * k, Color(rc.r, rc.g, rc.b, 0.55 * k))
			_draw_item(c, 2.0 * (0.6 + 0.4 * k), _toast_item)
			draw_string(font, c + Vector2(-300, 140), str(_toast_item.name), HORIZONTAL_ALIGNMENT_CENTER, 600, 40, Color(1, 1, 1, k))
		else:
			draw_fish(c, s)


func _draw_xp_bar() -> void:
	var sc := 1.0 + _xp_bump * 0.18
	var star_c := Vector2(56, 198)
	_draw_star5(star_c, 24.0 * sc, Color(1.0, 0.84, 0.25))
	var font := get_theme_default_font()
	draw_string(font, star_c + Vector2(-20, 8), str(Game.level), HORIZONTAL_ALIGNMENT_CENTER, 40, 22, Color(0.28, 0.18, 0.3))
	var bar := Rect2(Vector2(90, 186), Vector2(150, 22))
	draw_rect(bar.grow(2), Color(0.25, 0.18, 0.35, 0.55))
	draw_rect(bar, Color(1.0, 1.0, 1.0, 0.28))
	var fill_w := bar.size.x * clampf(_xp_shown, 0.0, 1.0)
	if fill_w > 2.0:
		var segs := [Color(1.0, 0.52, 0.62), Color(1.0, 0.82, 0.32), Color(0.42, 0.88, 0.62), Color(0.45, 0.72, 1.0)]
		var sw := bar.size.x / segs.size()
		for i in segs.size():
			var x0 := i * sw
			var w := clampf(fill_w - x0, 0.0, sw)
			if w > 0.5:
				draw_rect(Rect2(Vector2(bar.position.x + x0, bar.position.y), Vector2(w, bar.size.y)), segs[i])


func _draw_star5(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0 - PI * 0.5
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)


func _wardrobe_open() -> bool:
	var p := get_tree().get_first_node_in_group("player") as KittenPlayer
	return p != null and (p.activity is WardrobeSpot or p._emote_wheel != null)


func _draw_help(a: float) -> void:
	var font := get_theme_default_font()
	var fs := 20
	var row := 28.0
	var r := Rect2(Vector2(24, 224), Vector2(700, 20 + row * HELP_LINES.size()))
	draw_rect(r, Color(0.16, 0.12, 0.25, 0.55 * a))
	for i in HELP_LINES.size():
		var y := r.position.y + 30.0 + i * row
		draw_string(font, Vector2(r.position.x + 16, y), HELP_LINES[i][0], HORIZONTAL_ALIGNMENT_LEFT, 270, fs, Color(1.0, 0.85, 0.5, a))
		draw_string(font, Vector2(r.position.x + 290, y), HELP_LINES[i][1], HORIZONTAL_ALIGNMENT_LEFT, 400, fs, Color(1, 1, 1, a))


func draw_fish(c: Vector2, s: float) -> void:
	var gold := Color(1.0, 0.8, 0.25)
	var deep := Color(0.92, 0.55, 0.15)
	var body := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		body.append(c + Vector2(cos(a) * 26.0, sin(a) * 17.0) * s)
	draw_colored_polygon(body, gold)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-20, 0) * s, c + Vector2(-40, -16) * s, c + Vector2(-40, 16) * s]), deep)
	draw_circle(c + Vector2(12, -4) * s, 3.5 * s, Color(0.2, 0.12, 0.08))
	draw_polyline(body + PackedVector2Array([body[0]]), Color(0.55, 0.3, 0.1), 2.5 * s, true)


func draw_yarn(c: Vector2, s: float) -> void:
	var gold := Color(1.0, 0.82, 0.3)
	draw_circle(c, 26.0 * s, gold)
	var line := Color(0.85, 0.55, 0.15)
	for k in 3:
		draw_arc(c + Vector2(-8 + k * 8, -4 + k * 4) * s, (14.0 + k * 4.0) * s, -0.6 + k * 0.5, 1.6 + k * 0.5, 12, line, 3.0 * s, true)
	draw_arc(c, 26.0 * s, 0, TAU, 32, Color(0.6, 0.35, 0.1), 3.0 * s, true)
	draw_line(c + Vector2(18, 18) * s, c + Vector2(34, 30) * s, line, 3.0 * s, true)


## The item's wardrobe icon, drawn big for the "you won it!" pop-up.
func _draw_item(c: Vector2, k: float, item: Dictionary) -> void:
	draw_set_transform(c, 0.0, Vector2.ONE * k)
	_draw_slot(item)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_slot(item: Dictionary) -> void:
	# Mirrors WardrobeUI.draw_slot_icon on this canvas.
	var a: Color = item.colors[0]
	var b: Color = item.colors[1]
	match int(item.slot):
		0:
			var pts := PackedVector2Array()
			for i in 13:
				var ang := PI + PI * i / 12.0
				pts.append(Vector2(cos(ang) * 28.0, sin(ang) * 26.0 + 12.0))
			draw_colored_polygon(pts, a)
			draw_rect(Rect2(Vector2(-32, 10), Vector2(64, 8)), b)
		1:
			for sx: float in [-1.0, 1.0]:
				draw_circle(Vector2(sx * 16, 0), 13.0, a)
				draw_circle(Vector2(sx * 16, 0), 8.0, Color(0.75, 0.9, 1.0))
		2:
			draw_arc(Vector2(0, -6), 24.0, 0.2, PI - 0.2, 14, a, 12.0, true)
			draw_rect(Rect2(Vector2(6, 8), Vector2(12, 22)), b)
		3:
			for sx: float in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(sx * 4, 4), Vector2(sx * 34, -22), Vector2(sx * 30, 14)]), a)
		_:
			WardrobeUI.draw_coat_icon(self, Vector2.ZERO, 1.0, item.colors, str(item.get("shape", "coat")))


func _draw_ability(c: Vector2, s: float, id: String, col: Color) -> void:
	match id:
		"ability_flutter":
			# Two pairs of fairy wings.
			for sx: float in [-1.0, 1.0]:
				draw_set_transform(c + Vector2(sx * 26, -10) * s, sx * 0.5, Vector2(1.0, 0.6))
				draw_circle(Vector2.ZERO, 30.0 * s, col)
				draw_set_transform(c + Vector2(sx * 20, 22) * s, sx * -0.4, Vector2(1.0, 0.6))
				draw_circle(Vector2.ZERO, 20.0 * s, col)
			draw_set_transform_matrix(Transform2D.IDENTITY)
		"ability_dash":
			for k in 3:
				draw_line(c + Vector2(-50, -20 + k * 20) * s, c + Vector2(-10, -20 + k * 20) * s, col, 7.0 * s, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -34) * s, c + Vector2(48, 0) * s, c + Vector2(0, 34) * s]), col)
		_:
			# A leaf with its stem.
			draw_set_transform(c, -0.5, Vector2(1.0, 0.45))
			draw_circle(Vector2.ZERO, 50.0 * s, col)
			draw_set_transform_matrix(Transform2D.IDENTITY)
			draw_line(c + Vector2(-30, 30) * s, c + Vector2(-58, 56) * s, col, 6.0 * s, true)

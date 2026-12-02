class_name Hud
extends Control
## Crisp Storybook Glass HUD:
## - Top-left frosted counter pills (Fish Coins, Island Golden Yarn, Rainbow XP Level)
## - Top-center Island Arrival Banner (slides in when entering an island)
## - Storybook Celebration Cards for Badges, Gifts, Level-Ups, Abilities & Sea Friends
## - Zero idle redraws to save battery on Samsung Galaxy Tab S9.

var _coins: Label
var _yarn: Label
var _toast_icon := ""
var _toast_item: Dictionary = {}
var _toast_t := 0.0
var _toast_len := 2.4
var _toast_text := ""
var _queue: Array[Dictionary] = []
var _coin_bump := 0.0
var _yarn_bump := 0.0
var _xp_bump := 0.0
var _xp_shown := 0.0
var yarn_goal := 5

## The reward card's pop transform; icon helpers draw relative to it.
var _card_xf := Transform2D.IDENTITY

var _banner_title := ""
var _banner_sub := ""
var _banner_color := UiTheme.MINT
var _banner_t := 0.0
const BANNER_DUR := 3.0

var _help_t := 0.0
var _help_on := false
var _pad_prompt_badge := ""
var _pad_prompt_text := ""
var _safe := Vector4.ZERO
const HELP_LINES := [
	["W A S D / arrows", "walk (away from camera = forward)"],
	["Space", "jump (hold to glide / boost at sea)"],
	["Right drag / Q E", "orbit camera  ·  R to recenter"],
	["F", "interact / pounce dash / lantern"],
	["M", "meow to friends"],
	["G", "emote wheel"],
	["Tab / B", "wardrobe anywhere"],
	["I", "archipelago map"],
	["T", "day → sunset → night"],
	["O", "settings"],
	["H", "show / hide help"],
]
const GAMEPAD_HELP_LINES := [
	["Left Stick", "walk / swim / steer sea friend"],
	["Right Stick", "orbit camera  ·  R3 recenter"],
	["LT / RT", "zoom camera out / in"],
	["A", "jump (hold to glide / boost at sea)"],
	["B / RB", "pounce dash  ·  B closes menus / hops off"],
	["X", "interact / lantern"],
	["Y", "meow to friends"],
	["LB", "hold or tap for emote wheel"],
	["D-Pad ↑ / Start", "archipelago map"],
	["D-Pad ↓", "wardrobe anywhere"],
	["Select / Back", "settings"],
	["D-Pad ← / →", "day · sunset · night  ·  show / hide help"],
]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe = UiTheme.safe_margins(get_viewport())
	_coins = _label(Vector2(92.0 + _safe.x, 27.0 + _safe.y))
	_yarn = _label(Vector2(92.0 + _safe.x, 99.0 + _safe.y))
	get_viewport().size_changed.connect(_on_viewport_resized)
	Game.coins_changed.connect(_on_coins_changed)
	Game.yarn_changed.connect(_on_yarn_changed)
	Game.island_changed.connect(_on_island_changed)
	Game.xp_changed.connect(_on_xp_changed)
	Game.toast.connect(_on_toast)
	Game.item_unlocked.connect(_on_item_unlocked)
	Game.input_mode_changed.connect(_on_input_mode_changed)
	_coins.text = str(Game.coins)
	_update_yarn()
	var pr := Game.xp_progress()
	_xp_shown = float(pr.x) / maxf(1.0, float(pr.y))
	if not OS.has_feature("mobile"):
		_help_on = true
		_help_t = 35.0
	queue_redraw()


func _exit_tree() -> void:
	if is_inside_tree() and get_viewport() and get_viewport().size_changed.is_connected(_on_viewport_resized):
		get_viewport().size_changed.disconnect(_on_viewport_resized)
	if not is_instance_valid(Game):
		return
	if Game.coins_changed.is_connected(_on_coins_changed):
		Game.coins_changed.disconnect(_on_coins_changed)
	if Game.yarn_changed.is_connected(_on_yarn_changed):
		Game.yarn_changed.disconnect(_on_yarn_changed)
	if Game.island_changed.is_connected(_on_island_changed):
		Game.island_changed.disconnect(_on_island_changed)
	if Game.xp_changed.is_connected(_on_xp_changed):
		Game.xp_changed.disconnect(_on_xp_changed)
	if Game.toast.is_connected(_on_toast):
		Game.toast.disconnect(_on_toast)
	if Game.item_unlocked.is_connected(_on_item_unlocked):
		Game.item_unlocked.disconnect(_on_item_unlocked)
	if Game.input_mode_changed.is_connected(_on_input_mode_changed):
		Game.input_mode_changed.disconnect(_on_input_mode_changed)


func _on_viewport_resized() -> void:
	_safe = UiTheme.safe_margins(get_viewport())
	if _coins:
		_coins.position = Vector2(92.0 + _safe.x, 27.0 + _safe.y)
	if _yarn:
		_yarn.position = Vector2(92.0 + _safe.x, 99.0 + _safe.y)
	queue_redraw()


func _on_input_mode_changed(_is_gamepad: bool) -> void:
	if not _is_gamepad:
		_pad_prompt_badge = ""
		_pad_prompt_text = ""
	queue_redraw()


func _on_coins_changed(n: int) -> void:
	_coins.text = str(n)
	_coin_bump = 1.0
	queue_redraw()


func _on_yarn_changed(_n: int) -> void:
	_update_yarn()
	_yarn_bump = 1.0
	queue_redraw()


func _on_island_changed(id: String) -> void:
	_update_yarn()
	if id != "sea" and WorldMapUI.TITLES.has(id):
		_banner_title = WorldMapUI.TITLES[id]
		_banner_sub = "%d / %d Golden Yarn" % [Game.island_yarn(id), yarn_goal]
		_banner_color = WorldMapUI.BIOME_COLORS.get(id, UiTheme.MINT)
		_banner_t = BANNER_DUR
	queue_redraw()


func _on_xp_changed(_total: int, _lv: int, _in_l: int, _need: int) -> void:
	_xp_bump = 1.0
	queue_redraw()


func _on_toast(icon: String, text: String) -> void:
	var dur := 3.2 if (icon.begins_with("ability_") or icon in ["badge", "level", "ride"]) else 2.4
	_push_toast({"icon": icon, "text": text, "len": dur})


func _on_item_unlocked(id: String) -> void:
	OutfitIcons.request(id, true)
	_push_toast({"icon": "gift", "item": OutfitCatalog.get_item(id), "len": 2.8})


func _update_yarn() -> void:
	_yarn.text = "%d/%d" % [Game.island_yarn(Game.current_island), yarn_goal]


func _label(pos: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_override("font", UiTheme.font_bold())
	l.add_theme_font_size_override("font_size", 38)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color(0.18, 0.12, 0.28, 0.9))
	l.add_theme_constant_override("outline_size", 8)
	add_child(l)
	return l


func _process(delta: float) -> void:
	if InputMap.has_action("help") and Input.is_action_just_pressed("help") \
			and not _menu_open() and not SchoolArena.is_copy_game_active() and not SchoolArena.is_victory_open() and not RaceArena.is_active():
		_help_on = not (_help_on and _help_t > 0.0)
		_help_t = 9999.0 if _help_on else 0.0
		queue_redraw()
	var in_race := RaceArena.is_active()
	if _coins and _coins.visible == in_race:
		_coins.visible = not in_race
		_yarn.visible = not in_race
		queue_redraw()
	var pad_dirty := _update_gamepad_prompt()
	var helping := _help_t > 0.0
	_help_t = maxf(0.0, _help_t - delta)
	var banner_on := _banner_t > 0.0
	_banner_t = maxf(0.0, _banner_t - delta)
	var had_bump := _coin_bump > 0.0 or _yarn_bump > 0.0 or _xp_bump > 0.0
	_coin_bump = maxf(0.0, _coin_bump - delta * 4.0)
	_yarn_bump = maxf(0.0, _yarn_bump - delta * 3.2)
	_xp_bump = maxf(0.0, _xp_bump - delta * 3.2)
	var pr := Game.xp_progress()
	var xp_target := float(pr.x) / maxf(1.0, float(pr.y))
	var xp_moving := absf(_xp_shown - xp_target) > 0.003
	if xp_moving:
		_xp_shown = lerpf(_xp_shown, xp_target, 1.0 - exp(-delta * 8.0))
	var showing := _toast_t > 0.0
	# Reward cards wait while a Cat School victory card or Paw Prix event is active.
	var held := SchoolArena.is_victory_open() or in_race
	if not held:
		_toast_t = maxf(0.0, _toast_t - delta)
	if _toast_t <= 0.0 and not _queue.is_empty() and not held:
		_show_toast(_queue.pop_front())
	# Only redraw while something is animating (zero idle cost on Tab S9).
	if pad_dirty or helping or banner_on or (showing and not held) or (_toast_t > 0.0 and not held) or had_bump or xp_moving:
		queue_redraw()


func _update_gamepad_prompt() -> bool:
	var want_badge := ""
	var want_text := ""
	if Game.gamepad_mode and not _menu_open() and not SchoolArena.is_copy_game_active() and not SchoolArena.is_victory_open() and not RaceArena.is_active():
		var p := get_tree().get_first_node_in_group("player") as KittenPlayer
		if p:
			if p.activity != null:
				if p.activity is Cannon:
					if not (p.activity as Cannon)._flying:
						want_badge = "A"
						want_text = "Fire  ·  Stick Aim  ·  B Exit"
				elif p.activity is Swing:
					want_badge = "X"
					want_text = "Push  ·  A / B Hop Off"
				elif p.activity is Dolphin:
					want_badge = "A"
					want_text = "Leap  ·  X / B Hop Off"
				elif p.activity is Seat:
					want_badge = "B"
					want_text = "Hop Up"
				elif p.activity is LadderClimb:
					want_badge = "B"
					want_text = "Hop Off"
			else:
				var it := p.best_interactable()
				if it != null:
					want_badge = "X"
					want_text = it.prompt_label if it.prompt_label != "" else _prompt_label_for(it.icon)
				elif p.can_return_to_lantern():
					want_badge = "X"
					want_text = "Return to Lantern"
				elif p.can_dash():
					want_badge = "B"
					want_text = "Pounce Dash"
	if want_badge != _pad_prompt_badge or want_text != _pad_prompt_text:
		_pad_prompt_badge = want_badge
		_pad_prompt_text = want_text
		return true
	return false


static func _prompt_label_for(ic: Interactable.Icon) -> String:
	match ic:
		Interactable.Icon.HEART: return "Rescue"
		Interactable.Icon.CANNON: return "Cannon"
		Interactable.Icon.BOOK: return "Read"
		Interactable.Icon.SLEEP: return "Nap"
		Interactable.Icon.SWING: return "Swing"
		Interactable.Icon.HANGER: return "Wardrobe"
		Interactable.Icon.MIRROR: return "Mirror"
		Interactable.Icon.GIFT: return "Capsule"
		Interactable.Icon.PUSH: return "Spin"
		Interactable.Icon.SIT: return "Sit"
		Interactable.Icon.EAT: return "Treat"
		Interactable.Icon.TROPHY: return "Paw Prix"
		_: return "Interact"


func _push_toast(t: Dictionary) -> void:
	if _toast_t > 0.0:
		_queue.append(t)
	else:
		_show_toast(t)
	queue_redraw()


func _show_toast(t: Dictionary) -> void:
	_toast_icon = t.icon
	_toast_item = t.get("item", {})
	_toast_text = t.get("text", "")
	_toast_len = t.len
	_toast_t = t.len


func _draw() -> void:
	if RaceArena.is_active():
		return
	# Top-left frosted glass counter pills.
	var sl := _safe.x
	var st := _safe.y
	var coin_w := maxf(178.0, 108.0 + float(_coins.text.length()) * 24.0)
	var coin_r := Rect2(Vector2(20.0 + sl, 20.0 + st), Vector2(coin_w, 60))
	UiTheme.draw_glass_rect(self, coin_r, UiTheme.GLASS_DARK, Color(1.0, 0.90, 0.56, 0.72), 30, 8, 2)
	draw_fish(Vector2(54.0 + sl, 50.0 + st), 0.92 + _coin_bump * 0.25)

	var yarn_r := Rect2(Vector2(20.0 + sl, 92.0 + st), Vector2(188, 60))
	var yarn_done := Game.island_yarn(Game.current_island) >= yarn_goal
	var yarn_rim := UiTheme.MINT if yarn_done else Color(1.0, 0.88, 0.52, 0.72)
	UiTheme.draw_glass_rect(self, yarn_r, UiTheme.GLASS_DARK, yarn_rim, 30, 8, 2)
	draw_yarn(Vector2(54.0 + sl, 122.0 + st), 0.92 + _yarn_bump * 0.30)

	_draw_xp_pill()

	var at_school := SchoolArena.active != null and is_instance_valid(SchoolArena.active)
	if _banner_t > 0.0 and _toast_t <= 0.0 and not _menu_open() and not at_school:
		_draw_island_banner()
	if _help_t > 0.0 and not _menu_open() and not at_school:
		_draw_help(clampf(_help_t / 1.5, 0.0, 1.0))
	if Game.gamepad_mode and _pad_prompt_text != "" and not _menu_open():
		_draw_gamepad_prompt()
	if _toast_t > 0.0 and not SchoolArena.is_victory_open():
		_draw_toast_card()


func _draw_xp_pill() -> void:
	var pill := Rect2(Vector2(20.0 + _safe.x, 164.0 + _safe.y), Vector2(236, 48))
	UiTheme.draw_glass_rect(self, pill, UiTheme.GLASS_DARK, Color(1, 1, 1, 0.55), 24, 8, 2)
	var sc := 1.0 + _xp_bump * 0.18
	var star_c := Vector2(52.0 + _safe.x, 188.0 + _safe.y)
	_draw_star5(star_c, 22.0 * sc, UiTheme.GOLD)
	var fb := UiTheme.font_bold()
	draw_string(fb, star_c + Vector2(-18, 7), str(Game.level), HORIZONTAL_ALIGNMENT_CENTER, 36, 19, UiTheme.INK)
	var bar := Rect2(Vector2(84.0 + _safe.x, 179.0 + _safe.y), Vector2(154, 18))
	UiTheme.draw_glass_rect(self, bar, Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.45), 9, 0, 1)
	var fill_w := bar.size.x * clampf(_xp_shown, 0.0, 1.0)
	if fill_w > 6.0:
		var segs := [Color(1.0, 0.50, 0.62), Color(1.0, 0.80, 0.30), Color(0.36, 0.86, 0.60), Color(0.38, 0.72, 1.0)]
		var sw := bar.size.x / segs.size()
		for i in segs.size():
			var x0 := i * sw
			var w := clampf(fill_w - x0, 0.0, sw)
			if w > 1.0:
				var r := 8 if (i == 0 or w >= fill_w - x0 - 0.5) else 2
				UiTheme.draw_glass_rect(self, Rect2(Vector2(bar.position.x + x0, bar.position.y + 1), Vector2(w, bar.size.y - 2)), segs[i], Color(0, 0, 0, 0), r, 0, 0)
		# Gloss highlight strip across the XP bar.
		draw_rect(Rect2(Vector2(bar.position.x + 4, bar.position.y + 3), Vector2(maxf(0.0, fill_w - 8.0), 4.0)), Color(1, 1, 1, 0.32))


func _draw_island_banner() -> void:
	var enter := clampf((BANNER_DUR - _banner_t) / 0.32, 0.0, 1.0)
	var exit_a := clampf(_banner_t / 0.45, 0.0, 1.0)
	var a := minf(enter, exit_a)
	var slide := (1.0 - UiTheme.ease_out_back(enter)) * -26.0
	var bw := 320.0
	var bh := 66.0
	var rect := Rect2(Vector2((size.x - bw) * 0.5, 22.0 + _safe.y + slide), Vector2(bw, bh))
	var bg := Color(UiTheme.GLASS_DARK.r, UiTheme.GLASS_DARK.g, UiTheme.GLASS_DARK.b, 0.68 * a)
	var rim := Color(_banner_color.r, _banner_color.g, _banner_color.b, 0.90 * a)
	UiTheme.draw_glass_rect(self, rect, bg, rim, 24, 12, 2)
	var dot_c := Vector2(rect.position.x + 30.0, rect.get_center().y)
	draw_circle(dot_c, 10.0, Color(_banner_color.r, _banner_color.g, _banner_color.b, a))
	draw_arc(dot_c, 10.0, 0.0, TAU, 20, Color(1, 1, 1, 0.85 * a), 2.0, true)
	draw_string(UiTheme.font_bold(), rect.position + Vector2(46, 31), _banner_title, HORIZONTAL_ALIGNMENT_CENTER, bw - 62, 24, Color(1, 1, 1, a))
	draw_string(UiTheme.font_regular(), rect.position + Vector2(46, 53), _banner_sub, HORIZONTAL_ALIGNMENT_CENTER, bw - 62, 15, Color(1.0, 0.95, 0.78, 0.92 * a))


func _draw_toast_card() -> void:
	var enter := clampf((_toast_len - _toast_t) / 0.28, 0.0, 1.0)
	var exit_a := clampf(_toast_t / 0.32, 0.0, 1.0)
	var a := minf(enter, exit_a)
	var pop := UiTheme.ease_out_back(enter)
	var c := Vector2(size.x * 0.5, size.y * 0.25)

	var accent := UiTheme.GOLD
	var tag := "REWARD!"
	var subtitle := _toast_text
	if _toast_icon == "yarn":
		accent = UiTheme.GOLD
		tag = "GOLDEN YARN!"
		subtitle = "Golden Yarn Ball!"
	elif _toast_icon == "level":
		accent = UiTheme.GOLD
		tag = "LEVEL UP!"
	elif _toast_icon == "badge":
		accent = UiTheme.CORAL
		tag = "BADGE UNLOCKED!"
	elif _toast_icon == "ride":
		accent = UiTheme.AQUA
		tag = "SEA FRIEND!"
	elif _toast_icon.begins_with("ability_"):
		accent = UiTheme.MINT
		tag = "NEW ABILITY!"
	elif _toast_icon == "gift" and not _toast_item.is_empty():
		accent = OutfitCatalog.RARITY_COLORS[_toast_item.rarity]
		tag = "NEW OUTFIT!"
		subtitle = str(_toast_item.name)

	var cw := clampf(440.0, 380.0, size.x * 0.55)
	var ch := 196.0
	var card := Rect2(c - Vector2(cw * 0.5, ch * 0.5), Vector2(cw, ch))

	# Pops in with a spring; on the way out it shrinks as it fades, so the
	# icon and title leave with the card instead of blinking off.
	var out_k := smoothstep(0.0, 1.0, exit_a)
	var scl := lerpf(0.75, 1.0, pop) * lerpf(0.6, 1.0, out_k)
	_card_xf = Transform2D(0.0, c) * Transform2D(0.0, Vector2.ONE * scl, 0.0, Vector2.ZERO) * Transform2D(0.0, -c)
	draw_set_transform_matrix(_card_xf)
	UiTheme.draw_glass_rect(self, card, Color(0.16, 0.11, 0.28, 0.86 * a), Color(accent.r, accent.g, accent.b, 0.95 * a), 28, 18, 3)

	# Rotating sunburst rays behind the icon.
	var ic := Vector2(c.x, card.position.y + 84.0)
	for i in 8:
		var ang := TAU * float(i) / 8.0 + _toast_t * 0.9
		var d := Vector2(cos(ang), sin(ang))
		draw_line(ic + d * 24.0, ic + d * 64.0, Color(accent.r, accent.g, accent.b, 0.22 * a), 6.0, true)
	draw_circle(ic, 46.0, Color(accent.r, accent.g, accent.b, 0.34 * a))
	draw_arc(ic, 46.0, 0.0, TAU, 32, Color(1, 1, 1, 0.72 * a), 2.5, true)

	# Header pill tag.
	var tag_r := Rect2(Vector2(c.x - 108.0, card.position.y - 16.0), Vector2(216.0, 32.0))
	UiTheme.draw_glass_rect(self, tag_r, Color(accent.r, accent.g, accent.b, a), Color(1, 1, 1, 0.9 * a), 16, 6, 2)
	var fb := UiTheme.font_bold()
	draw_string(fb, tag_r.position + Vector2(0, 22), tag, HORIZONTAL_ALIGNMENT_CENTER, tag_r.size.x, 16, Color(0.18, 0.12, 0.24, a) if accent.get_luminance() > 0.62 else Color(1, 1, 1, a))

	# Center icon.
	if _toast_icon == "yarn":
		draw_yarn(ic, 1.45)
	elif _toast_icon == "level":
		_draw_star5(ic, 34.0, Color(1.0, 0.96, 0.76, a))
	elif _toast_icon == "badge":
		_draw_star5(ic, 30.0, Color(1.0, 0.88, 0.36, a))
	elif _toast_icon == "ride":
		draw_arc(ic + Vector2(0, 4), 26.0, PI * 0.1, PI * 0.9, 18, Color(1, 1, 1, a), 6.0, true)
		draw_arc(ic + Vector2(0, -8), 18.0, PI * 0.1, PI * 0.9, 14, Color(1, 1, 1, a), 5.0, true)
	elif _toast_icon.begins_with("ability_"):
		_draw_ability(ic, 0.72, _toast_icon, Color(1, 1, 1, a))
	elif _toast_icon == "gift" and not _toast_item.is_empty():
		_draw_item(ic, 1.15, _toast_item, a)
	else:
		draw_fish(ic, 1.35)

	# Main title text.
	draw_string(fb, Vector2(card.position.x + 18, card.end.y - 26), subtitle, HORIZONTAL_ALIGNMENT_CENTER, cw - 36, 26, Color(1, 1, 1, a))
	_card_xf = Transform2D.IDENTITY
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_star5(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0 - PI * 0.5
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)


func _menu_open() -> bool:
	var p := get_tree().get_first_node_in_group("player") as KittenPlayer
	return p != null and (p.activity is WardrobeSpot or p.activity is RidePicker or p.activity is TeacherNpc or p.activity is RaceGate or p._emote_wheel != null or p._map_ui != null or p._settings_ui != null)


func _draw_help(a: float) -> void:
	var fb := UiTheme.font_bold()
	var fr := UiTheme.font_regular()
	var fs := 17
	var row := 26.0
	var lines: Array = GAMEPAD_HELP_LINES if Game.gamepad_mode else HELP_LINES
	var r := Rect2(Vector2(20.0 + _safe.x, 224.0 + _safe.y), Vector2(540, 26 + row * lines.size()))
	UiTheme.draw_glass_rect(self, r, Color(0.14, 0.10, 0.24, 0.62 * a), Color(1, 1, 1, 0.35 * a), 18, 8, 2)
	for i in lines.size():
		var y := r.position.y + 30.0 + i * row
		draw_string(fb, Vector2(r.position.x + 16, y), lines[i][0], HORIZONTAL_ALIGNMENT_LEFT, 195, fs, Color(1.0, 0.88, 0.52, a))
		draw_string(fr, Vector2(r.position.x + 215, y), lines[i][1], HORIZONTAL_ALIGNMENT_LEFT, 315, fs, Color(1, 1, 1, 0.94 * a))


func _draw_gamepad_prompt() -> void:
	var fb := UiTheme.font_bold()
	var txt_w := fb.get_string_size(_pad_prompt_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var pw := maxf(164.0, txt_w + 84.0)
	var ph := 54.0
	var r := Rect2(Vector2(size.x - pw - 28.0 - _safe.z, size.y - ph - 26.0 - _safe.w), Vector2(pw, ph))
	UiTheme.draw_glass_rect(self, r, UiTheme.GLASS_DARK, Color(1.0, 0.94, 0.72, 0.82), 27, 10, 2)
	var badge_col := Color(0.24, 0.56, 0.96)
	if _pad_prompt_badge == "A":
		badge_col = Color(0.26, 0.78, 0.44)
	elif _pad_prompt_badge == "B":
		badge_col = Color(0.94, 0.30, 0.34)
	var bc := Vector2(r.position.x + 30.0, r.get_center().y)
	draw_circle(bc, 17.0, badge_col)
	draw_arc(bc, 17.0, 0.0, TAU, 24, Color.WHITE, 2.2, true)
	draw_string(fb, bc + Vector2(-14, 7), _pad_prompt_badge, HORIZONTAL_ALIGNMENT_CENTER, 28, 19, Color.WHITE)
	draw_string(fb, Vector2(r.position.x + 58.0, r.position.y + 34.0), _pad_prompt_text, HORIZONTAL_ALIGNMENT_LEFT, pw - 74.0, 20, Color.WHITE)


func draw_fish(c: Vector2, s: float) -> void:
	var gold := Color(1.0, 0.82, 0.26)
	var deep := Color(0.94, 0.56, 0.14)
	var body := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		body.append(c + Vector2(cos(a) * 23.0, sin(a) * 15.0) * s)
	draw_colored_polygon(body, gold)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-18, 0) * s, c + Vector2(-35, -14) * s, c + Vector2(-35, 14) * s]), deep)
	draw_circle(c + Vector2(10, -3) * s, 3.2 * s, Color(0.2, 0.12, 0.08))
	draw_circle(c + Vector2(11, -4) * s, 1.1 * s, Color.WHITE)
	draw_polyline(body + PackedVector2Array([body[0]]), Color(0.55, 0.3, 0.1), 2.2 * s, true)


func draw_yarn(c: Vector2, s: float) -> void:
	var gold := Color(1.0, 0.84, 0.30)
	draw_circle(c, 22.0 * s, gold)
	var line := Color(0.84, 0.54, 0.14)
	for k in 3:
		draw_arc(c + Vector2(-7 + k * 7, -3 + k * 3.5) * s, (12.0 + k * 3.5) * s, -0.6 + k * 0.5, 1.6 + k * 0.5, 12, line, 2.6 * s, true)
	draw_arc(c, 22.0 * s, 0, TAU, 28, Color(0.6, 0.35, 0.1), 2.5 * s, true)
	draw_line(c + Vector2(15, 15) * s, c + Vector2(28, 25) * s, line, 2.5 * s, true)


func _draw_item(c: Vector2, k: float, item: Dictionary, alpha := 1.0) -> void:
	draw_set_transform_matrix(_card_xf * Transform2D(0.0, Vector2.ONE * k, 0.0, c))
	# A picture of the real item (OutfitIcons), faded in the moment it's ready
	# (the simple shape only where nothing renders at all).
	var id := str(item.get("id", ""))
	var pic := OutfitIcons.icon(id)
	if pic:
		draw_texture_rect(pic, Rect2(Vector2(-48, -48), Vector2(96, 96)), false, Color(1, 1, 1, alpha * OutfitIcons.fade(id)))
	elif not OutfitIcons.enabled():
		_draw_slot(item)
	draw_set_transform_matrix(_card_xf)


func _draw_slot(item: Dictionary) -> void:
	WardrobeUI.draw_slot_icon(self, int(item.slot), Vector2.ZERO, 1.0, item.colors, str(item.get("shape", "")))


func _draw_ability(c: Vector2, s: float, id: String, col: Color) -> void:
	match id:
		"ability_flutter":
			for sx: float in [-1.0, 1.0]:
				draw_set_transform_matrix(_card_xf * Transform2D(sx * 0.5, Vector2(1.0, 0.6), 0.0, c + Vector2(sx * 26, -10) * s))
				draw_circle(Vector2.ZERO, 30.0 * s, col)
				draw_set_transform_matrix(_card_xf * Transform2D(sx * -0.4, Vector2(1.0, 0.6), 0.0, c + Vector2(sx * 20, 22) * s))
				draw_circle(Vector2.ZERO, 20.0 * s, col)
			draw_set_transform_matrix(_card_xf)
		"ability_dash":
			for k in 3:
				draw_line(c + Vector2(-50, -20 + k * 20) * s, c + Vector2(-10, -20 + k * 20) * s, col, 7.0 * s, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -34) * s, c + Vector2(48, 0) * s, c + Vector2(0, 34) * s]), col)
		_:
			draw_set_transform_matrix(_card_xf * Transform2D(-0.5, Vector2(1.0, 0.45), 0.0, c))
			draw_circle(Vector2.ZERO, 50.0 * s, col)
			draw_set_transform_matrix(_card_xf)
			draw_line(c + Vector2(-30, 30) * s, c + Vector2(-58, 56) * s, col, 6.0 * s, true)

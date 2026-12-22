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
var _count_tw: Tween
var _yarn_bump := 0.0
var _xp_bump := 0.0
var _xp_shown := 0.0
var yarn_goal := 5

## The reward card's pop transform; icon helpers draw relative to it.
var _card_xf := Transform2D.IDENTITY

var _banner_title := ""
var _banner_color := UiTheme.MINT
var _banner_t := 0.0
const BANNER_DUR := 3.0

var _help_t := 0.0
var _help_on := false
var _pad_prompt_badge := ""
var _pad_prompt_text := ""
var _safe := Vector4.ZERO
var _pics := -1
## (Shown with H or D-pad right, for whoever sits next to her.)
const HELP_LINES := [
	["WASD / Arrows", "Walk"],
	["Space", "Jump (again: Glide)"],
	["F", "Play / Action"],
	["M / G", "Meow / Emotes"],
	["Tab / I", "Outfits / Map"],
	["O / H", "Settings / Help"],
]
const GAMEPAD_HELP_LINES := [
	["Left / Right Stick", "Walk / Camera"],
	["A / B", "Jump / Dash & Close"],
	["X / Y", "Play / Meow"],
	["LB", "Emotes"],
	["D-Pad ↑ / ↓", "Map / Outfits"],
	["Select", "Settings"],
]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe = UiTheme.safe_margins(get_viewport())
	_coins = _label(Vector2(100.0 + _safe.x, 26.0 + _safe.y))
	_yarn = _label(Vector2(100.0 + _safe.x, 106.0 + _safe.y))
	get_viewport().size_changed.connect(_on_viewport_resized)
	Game.coins_changed.connect(_on_coins_changed)
	Game.yarn_changed.connect(_on_yarn_changed)
	Game.island_changed.connect(_on_island_changed)
	Game.xp_changed.connect(_on_xp_changed)
	Game.toast.connect(_on_toast)
	Game.item_unlocked.connect(_on_item_unlocked)
	Game.input_mode_changed.connect(_on_input_mode_changed)
	Game.critter_found.connect(_on_critter_found)
	_coins.text = str(Game.coins)
	var fx := HudFx.new()
	fx.name = "HudFx"
	fx.hud = self
	add_child(fx)
	_update_yarn()
	var pr := Game.xp_progress()
	_xp_shown = float(pr.x) / maxf(1.0, float(pr.y))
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
	if Game.critter_found.is_connected(_on_critter_found):
		Game.critter_found.disconnect(_on_critter_found)


func _on_viewport_resized() -> void:
	_safe = UiTheme.safe_margins(get_viewport())
	if _coins:
		_coins.position = Vector2(100.0 + _safe.x, 26.0 + _safe.y)
	if _yarn:
		_yarn.position = Vector2(100.0 + _safe.x, 106.0 + _safe.y)
	queue_redraw()


func _on_input_mode_changed(_is_gamepad: bool) -> void:
	if not _is_gamepad:
		_pad_prompt_badge = ""
		_pad_prompt_text = ""
	queue_redraw()


func _on_coins_changed(n: int) -> void:
	# (Fish on their way to the counter aren't there yet.)
	_coins.text = str(maxi(0, n - HudFx.in_air()))
	_coin_bump = 1.0
	queue_redraw()


## Where the fish of the fish counter is.
func fish_spot() -> Vector2:
	return Vector2(60.0 + _safe.x, 52.0 + _safe.y)


func fish_landed() -> void:
	_on_coins_changed(Game.coins)
	_coins.pivot_offset = Vector2(0.0, _coins.size.y * 0.5)
	if _count_tw:
		_count_tw.kill()
	_coins.scale = Vector2(1.28, 1.28)
	_count_tw = create_tween()
	_count_tw.tween_property(_coins, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_yarn_changed(_n: int) -> void:
	_update_yarn()
	_yarn_bump = 1.0
	queue_redraw()


func _on_island_changed(id: String) -> void:
	_update_yarn()
	if id != "sea" and WorldMapUI.TITLES.has(id):
		_banner_title = WorldMapUI.TITLES[id]
		_banner_color = WorldMapUI.BIOME_COLORS.get(id, UiTheme.MINT)
		_banner_t = BANNER_DUR
	queue_redraw()


func _on_xp_changed(_total: int, _lv: int, _in_l: int, _need: int) -> void:
	_xp_bump = 1.0
	queue_redraw()


func _on_toast(icon: String, text: String) -> void:
	var dur := 3.2 if (icon.begins_with("ability_") or icon in ["badge", "level", "ride"] or icon.begins_with("ride:")) else 2.4
	_push_toast({"icon": icon, "text": text, "len": dur})


## A new critter for the book: its polaroid pops up, then flies into the book button.
func _on_critter_found(id: String) -> void:
	CritterPop.spawn(self, id)


func _on_item_unlocked(id: String) -> void:
	OutfitIcons.request(id, true)
	_push_toast({"icon": "gift", "item": OutfitCatalog.get_item(id), "len": 2.8})


func _update_yarn() -> void:
	_yarn.text = "%d/%d" % [Game.island_yarn(Game.current_island), yarn_goal]


func _label(pos: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_override("font", UiTheme.font_bold())
	l.add_theme_font_size_override("font_size", 42)
	UiTheme.puff_control(l, 42, func() -> Array: return [Color.WHITE, Color(0.28, 0.16, 0.44), {}])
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
	if UiStage.version != _pics:
		_pics = UiStage.version
		queue_redraw()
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
		Interactable.Icon.BRAID: return "Up!"
		Interactable.Icon.HORN: return "Magic!"
		Interactable.Icon.CAT: return "My cat"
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
	# Top-left counters: a real gold fish, a real ball of yarn, a real star.
	var sl := _safe.x
	var st := _safe.y
	var coin_w := maxf(190.0, 124.0 + float(_coins.text.length()) * 28.0)
	_pill(Rect2(Vector2(20.0 + sl, 20.0 + st), Vector2(coin_w, 66)), Color(1.0, 0.72, 0.30), 0.0)
	draw_fish(Vector2(60.0 + sl, 52.0 + st), 1.08 + _coin_bump * 0.35)
	var yarn_done := Game.island_yarn(Game.current_island) >= yarn_goal
	_pill(Rect2(Vector2(20.0 + sl, 100.0 + st), Vector2(206, 66)), UiTheme.MINT if yarn_done else Color(0.98, 0.56, 0.42), 0.0)
	draw_yarn(Vector2(60.0 + sl, 132.0 + st), 1.08 + _yarn_bump * 0.40)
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


## A jelly capsule: coloured rim, see-through dark middle, gloss on top.
func _pill(r: Rect2, col: Color, _unused: float) -> void:
	UiTheme.draw_story_rect(self, r, Color(0.24, 0.15, 0.44).lerp(col, 0.10) * Color(1, 1, 1, 0.82), col.lerp(Color.WHITE, 0.25), int(r.size.y * 0.5), 6.0, {"border_w": 4, "shadow": 9, "sheen": 0.26, "lip": Color(col.darkened(0.30), 0.95)})


func _draw_xp_pill() -> void:
	var pill := Rect2(Vector2(20.0 + _safe.x, 180.0 + _safe.y), Vector2(262, 56))
	_pill(pill, Color(0.52, 0.56, 1.0), 0.0)
	var bar := Rect2(Vector2(86.0 + _safe.x, 195.0 + _safe.y), Vector2(178, 22))
	UiTheme.draw_glass_rect(self, bar, Color(0.05, 0.02, 0.16, 0.55), Color(1, 1, 1, 0.38), 11, 0, 2)
	var fill_w := (bar.size.x - 4.0) * clampf(_xp_shown, 0.0, 1.0)
	if fill_w > 14.0:
		# One rainbow along the tube, then the tube's own roundness over it.
		var inner := Rect2(bar.position + Vector2(2, 2), Vector2(fill_w, bar.size.y - 4.0))
		var cols := [Color(1.0, 0.46, 0.60), Color(1.0, 0.80, 0.30), Color(0.36, 0.88, 0.60), Color(0.40, 0.72, 1.0), Color(0.72, 0.56, 1.0)]
		var pts := PackedVector2Array()
		var pc := PackedColorArray()
		for p in StoryBox._outline(inner.size, 9.0, 9.0):
			pts.append(inner.position + p)
			var u := clampf(p.x / maxf(bar.size.x, 1.0), 0.0, 0.999) * 4.0
			pc.append((cols[int(u)] as Color).lerp(cols[int(u) + 1], fposmod(u, 1.0)))
		draw_polygon(pts, pc)
		StoryBox._shade(get_canvas_item(), inner, 9.0, Color(1, 1, 1, 0.65), Color(1, 1, 1, 0.0), 0.0, 0.6)
		StoryBox._shade(get_canvas_item(), inner, 9.0, Color(0.2, 0.0, 0.3, 0.0), Color(0.2, 0.0, 0.3, 0.28), 0.55, 1.0)
	var sc := 1.0 + _xp_bump * 0.30
	var star_c := Vector2(54.0 + _safe.x, 206.0 + _safe.y)
	var pic := UiStage.shot("star")
	if pic:
		var s := 74.0 * sc
		draw_texture_rect(pic, Rect2(star_c - Vector2(s, s) * 0.5 + Vector2(0, 4), Vector2(s, s)), false, Color(0.08, 0.04, 0.2, 0.35))
		draw_texture_rect(pic, Rect2(star_c - Vector2(s, s) * 0.5, Vector2(s, s)), false)
	else:
		_draw_star5(star_c, 26.0 * sc, UiTheme.GOLD)
	UiTheme.draw_puffy(self, star_c + Vector2(-30, 12), str(Game.level), HORIZONTAL_ALIGNMENT_CENTER, 60, 25 if Game.level < 10 else 21, Color.WHITE, Color(0.58, 0.28, 0.04), {"shadow": 0.0})


func _draw_island_banner() -> void:
	var enter := clampf((BANNER_DUR - _banner_t) / 0.32, 0.0, 1.0)
	var exit_a := clampf(_banner_t / 0.45, 0.0, 1.0)
	var a := minf(enter, exit_a)
	var slide := (1.0 - UiTheme.ease_out_back(enter)) * -26.0
	var fb := UiTheme.font_bold()
	var tw := fb.get_string_size(_banner_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 52).x
	var c := Vector2(size.x * 0.5, 84.0 + _safe.y + slide * 3.0)
	var pop := lerpf(0.5, 1.0, UiTheme.ease_out_back(enter)) * lerpf(0.8, 1.0, exit_a)
	draw_set_transform(c, -0.02, Vector2.ONE * pop)
	# The island's name in big balloon letters, its yarn count on a tag below.
	UiTheme.draw_puffy(self, Vector2(-tw * 0.5 - 40.0, 18.0), _banner_title, HORIZONTAL_ALIGNMENT_CENTER, tw + 80.0, 52, Color(_banner_color.lerp(Color.WHITE, 0.22), a), _banner_color.darkened(0.60), {"sticker": true})
	if a > 0.5:
		var tag := Rect2(Vector2(-96.0, 36.0), Vector2(192.0, 46.0))
		UiTheme.draw_story_rect(self, tag, Color(1.0, 0.95, 0.82), _banner_color, 22, 5.0, {"border_w": 4, "shadow": 8})
		draw_yarn(tag.position + Vector2(34, 20), 0.80)
		UiTheme.draw_puffy(self, tag.position + Vector2(62, 29), "%d / %d" % [Game.island_yarn(Game.current_island), yarn_goal], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color.WHITE, Color(0.60, 0.30, 0.06), {"shadow": 0.0})
	draw_set_transform(Vector2.ZERO)


func _draw_toast_card() -> void:
	var enter := clampf((_toast_len - _toast_t) / 0.28, 0.0, 1.0)
	var exit_a := clampf(_toast_t / 0.32, 0.0, 1.0)
	var a := minf(enter, exit_a)
	var pop := UiTheme.ease_out_back(enter)
	var c := Vector2(size.x * 0.5, size.y * 0.25)

	var accent := UiTheme.GOLD
	var tag := "YAY!"
	var subtitle := _toast_text
	if _toast_icon == "yarn":
		accent = UiTheme.GOLD
		tag = "YARN!"
		subtitle = "%d / %d" % [Game.island_yarn(Game.current_island), yarn_goal]
	elif _toast_icon == "level":
		accent = UiTheme.GOLD
		tag = "LEVEL UP!"
	elif _toast_icon == "badge":
		accent = UiTheme.CORAL
		tag = "BADGE!"
	elif _toast_icon == "ride" or _toast_icon.begins_with("ride:"):
		accent = UiTheme.AQUA
		tag = "NEW FRIEND!" if _toast_icon == "ride" or _toast_icon.ends_with(":classic") else "NEW SKIN!"
	elif _toast_icon.begins_with("ability_"):
		accent = UiTheme.MINT
		tag = "NEW POWER!"
	elif _toast_icon == "gift" and not _toast_item.is_empty():
		accent = OutfitCatalog.RARITY_COLORS[_toast_item.rarity]
		tag = "NEW!"
		subtitle = str(_toast_item.name)

	var fb := UiTheme.font_bold()
	var name_w := fb.get_string_size(subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	var cw := clampf(name_w + 110.0, 460.0, minf(780.0, size.x * 0.7))
	var ch := 250.0
	var card := Rect2(c - Vector2(cw * 0.5, ch * 0.5 - 24.0), Vector2(cw, ch))

	# Pops in with a spring; on the way out it shrinks as it fades, so the
	# icon and title leave with the card instead of blinking off.
	var out_k := smoothstep(0.0, 1.0, exit_a)
	var scl := lerpf(0.45, 1.0, pop) * lerpf(0.6, 1.0, out_k)
	_card_xf = Transform2D(0.0, c) * Transform2D((1.0 - enter) * -0.2, Vector2.ONE * scl, 0.0, Vector2.ZERO) * Transform2D(0.0, -c)
	draw_set_transform_matrix(_card_xf)

	# Light bursting out from behind the card.
	var ic := Vector2(c.x, card.position.y + 96.0)
	for i in 16:
		var ang := TAU * float(i) / 16.0 + _toast_t * 0.5
		var reach := 300.0 if i % 2 == 0 else 230.0
		draw_polygon(PackedVector2Array([ic, ic + Vector2(cos(ang), sin(ang)) * reach, ic + Vector2(cos(ang + 0.20), sin(ang + 0.20)) * reach]),
			PackedColorArray([Color(accent.lerp(Color.WHITE, 0.35), 0.60 * a), Color(accent, 0.0), Color(accent, 0.0)]))
	if a > 0.02:
		UiTheme.draw_story_rect(self, card, Color(accent.lerp(Color.WHITE, 0.74), snappedf(a, 0.1)), Color(1, 1, 1, snappedf(a, 0.1)), 40, 12.0, {"border_w": 6, "shadow": 26, "lip": Color(accent.darkened(0.12), snappedf(a, 0.1))})
	for i in 12:
		var ang := TAU * float(i) / 12.0 - _toast_t * 0.8
		draw_polygon(PackedVector2Array([ic, ic + Vector2(cos(ang), sin(ang)) * 92.0, ic + Vector2(cos(ang + 0.26), sin(ang + 0.26)) * 92.0]),
			PackedColorArray([Color(1, 1, 1, 0.85 * a), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0)]))

	# What kind of good news it is, in balloon letters across the top edge.
	UiTheme.draw_puffy(self, Vector2(card.position.x, card.position.y + 14.0), tag, HORIZONTAL_ALIGNMENT_CENTER, cw, 38, Color(accent.lerp(Color.WHITE, 0.12), a), accent.darkened(0.58), {"sticker": true})

	# Center icon.
	if _toast_icon == "yarn":
		draw_yarn(ic, 2.6, a)
	elif _toast_icon == "level":
		_pic("star", ic, 150.0, a)
		UiTheme.draw_puffy(self, ic + Vector2(-60, 26), str(Game.level), HORIZONTAL_ALIGNMENT_CENTER, 120, 54, Color(1, 1, 1, a), Color(0.58, 0.28, 0.04), {"shadow": 0.0})
	elif _toast_icon == "badge":
		_pic("medal1", ic, 150.0, a)
	elif _toast_icon == "ride" or _toast_icon.begins_with("ride:"):
		_pic(_toast_icon if _toast_icon != "ride" else "ride:%s:%s" % [Game.selected_ride, Game.selected_ride_skin], ic, 170.0, a)
	elif _toast_icon.begins_with("ability_"):
		UiTheme.draw_gloss_circle(self, ic, 62.0, Color(accent, a), Color(1, 1, 1, a))
		_draw_ability(ic, 0.80, _toast_icon, Color(1, 1, 1, a))
	elif _toast_icon == "gift" and not _toast_item.is_empty():
		_draw_item(ic, 1.55, _toast_item, a)
	else:
		draw_fish(ic, 2.6, a)

	# Main title text.
	var tfs := 32
	if name_w > cw - 60.0:
		tfs = int(32.0 * (cw - 60.0) / name_w)
	UiTheme.draw_puffy(self, Vector2(card.position.x + 18, card.end.y - 38), subtitle, HORIZONTAL_ALIGNMENT_CENTER, cw - 36, tfs, Color(1, 1, 1, a), accent.darkened(0.58), {"shadow": 0.12})
	_card_xf = Transform2D.IDENTITY
	draw_set_transform_matrix(Transform2D.IDENTITY)


## A still of one of the 3D props (a plain star where nothing renders).
func _pic(what: String, c: Vector2, side: float, a := 1.0, on: CanvasItem = self) -> void:
	var t := UiStage.shot(what)
	if t:
		on.draw_texture_rect(t, Rect2(c - Vector2(side, side) * 0.5 + Vector2(0, side * 0.05), Vector2(side, side)), false, Color(0.10, 0.05, 0.22, 0.28 * a))
		on.draw_texture_rect(t, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), false, Color(1, 1, 1, a))
	else:
		_draw_star5(c, side * 0.28, Color(1.0, 0.88, 0.36, a))


func _draw_star5(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0 - PI * 0.5
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)


func _menu_open() -> bool:
	var p := get_tree().get_first_node_in_group("player") as KittenPlayer
	return p != null and (p.activity is WardrobeSpot or p.activity is RidePicker or p.activity is TeacherNpc or p.activity is RaceGate or p._emote_wheel != null or p._map_ui != null or p._settings_ui != null or p._book_ui != null)


func _draw_help(a: float) -> void:
	var fb := UiTheme.font_bold()
	var fr := UiTheme.font_regular()
	var fs := 20
	var row := 32.0
	var lines: Array = GAMEPAD_HELP_LINES if Game.gamepad_mode else HELP_LINES
	var r := Rect2(Vector2(20.0 + _safe.x, 250.0 + _safe.y), Vector2(460, 26 + row * lines.size()))
	if a > 0.05:
		UiTheme.draw_story_rect(self, r, Color(0.20, 0.12, 0.40, snappedf(0.82 * a, 0.05)), Color(0.80, 0.74, 1.0, snappedf(a, 0.05)), 26, 6.0, {"border_w": 4, "shadow": 10, "sheen": 0.08, "lip": Color(0.34, 0.24, 0.62, snappedf(a, 0.05))})
	for i in lines.size():
		var y := r.position.y + 30.0 + i * row
		draw_string(fb, Vector2(r.position.x + 16, y), lines[i][0], HORIZONTAL_ALIGNMENT_LEFT, 210, fs, Color(1.0, 0.88, 0.52, a))
		draw_string(fr, Vector2(r.position.x + 230, y), lines[i][1], HORIZONTAL_ALIGNMENT_LEFT, 220, fs, Color(1, 1, 1, 0.94 * a))


func _draw_gamepad_prompt() -> void:
	var fb := UiTheme.font_bold()
	var txt_w := fb.get_string_size(_pad_prompt_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var pw := maxf(180.0, txt_w + 108.0)
	var ph := 66.0
	var r := Rect2(Vector2(size.x - pw - 28.0 - _safe.z, size.y - ph - 26.0 - _safe.w), Vector2(pw, ph))
	_pill(r, Color(1.0, 0.78, 0.34), 0.0)
	UiTheme.draw_pad_badge(self, Vector2(r.position.x + 38.0, r.position.y + 30.0), _pad_prompt_badge, 21.0)
	UiTheme.draw_puffy(self, Vector2(r.position.x + 72.0, r.position.y + 39.0), _pad_prompt_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE, Color(0.30, 0.16, 0.46))


func draw_fish(c: Vector2, s: float, alpha := 1.0, on: CanvasItem = self) -> void:
	if UiStage.shot("fish"):
		_pic("fish", c, 62.0 * s, alpha, on)
		return
	var gold := Color(1.0, 0.82, 0.26)
	var deep := Color(0.94, 0.56, 0.14)
	var body := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		body.append(c + Vector2(cos(a) * 23.0, sin(a) * 15.0) * s)
	on.draw_colored_polygon(body, gold)
	on.draw_colored_polygon(PackedVector2Array([c + Vector2(-18, 0) * s, c + Vector2(-35, -14) * s, c + Vector2(-35, 14) * s]), deep)
	on.draw_circle(c + Vector2(10, -3) * s, 3.2 * s, Color(0.2, 0.12, 0.08))
	on.draw_circle(c + Vector2(11, -4) * s, 1.1 * s, Color.WHITE)
	on.draw_polyline(body + PackedVector2Array([body[0]]), Color(0.55, 0.3, 0.1), 2.2 * s, true)


func draw_yarn(c: Vector2, s: float, a := 1.0) -> void:
	if UiStage.shot("yarn"):
		_pic("yarn", c, 58.0 * s, a)
		return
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

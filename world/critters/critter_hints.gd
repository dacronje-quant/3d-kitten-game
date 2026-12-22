class_name CritterHints
extends Control
## Picture bubbles over the hidden critters close by, for children who can't read yet.
## Each shows what to do to bring that one out, drawn as the very button she would
## press: the blue meow button, the gold sit / nap / slide / swing button, the emote
## button with the emote to pick, the day-and-night button showing when it comes out,
## the jump button by a trampoline, a sea friend for the ones out at sea. A little hand
## taps on it, and the real button on screen glows to match (TouchControls.nudge, and
## EmoteWheel.wanted for the petal).
##
## Critter.hint says what each one wants; this only draws them. At most two at once,
## the nearest first, so it never gets busy. It sits under the buttons in the UI layer.
##
## A kitten with a wish (KittenWishes) has the same kind of bubble; that one comes first.

const MOST := 2
## Bubble radius close up and further off (screen pixels).
const R_NEAR := 84.0
const R_FAR := 62.0
## Keeps the bubbles off the edges (and below the row of buttons at the top).
const MARGIN := 14.0
const TOP := 112.0
const INK := Color(0.36, 0.22, 0.52)

var player: KittenPlayer
var controls: TouchControls
## Where it's put away (the title, the wardrobe...) the bubbles are too.
var hud: Control

var _pop: Dictionary = {}     # Critter -> 0..1, how far it has popped up
var _kind: Dictionary = {}    # Critter -> the hint it shows (kept while it shrinks away)
var _t := 0.0
var _drawn := false


func _ready() -> void:
	name = "CritterHints"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _exit_tree() -> void:
	EmoteWheel.wanted = ""
	if is_instance_valid(controls):
		controls.nudge = ""


func _process(delta: float) -> void:
	_t += delta
	var live := _wanted()
	for c: Node3D in live:
		_kind[c] = c.get("hint")
		_pop[c] = minf(1.0, float(_pop.get(c, 0.0)) + delta / 0.3)
	for c: Variant in _pop.keys():
		if not is_instance_valid(c):
			_pop.erase(c)
			_kind.erase(c)
		elif not live.has(c):
			_pop[c] = float(_pop[c]) - delta / 0.18
			if float(_pop[c]) <= 0.0:
				_pop.erase(c)
				_kind.erase(c)
	# The nearest one's button glows on screen.
	var first: String = str(live[0].get("hint")) if not live.is_empty() else ""
	if controls:
		controls.nudge = button_of(first)
	EmoteWheel.wanted = first.trim_prefix("emote:") if first.begins_with("emote:") else ""
	if not _pop.is_empty() or _drawn:
		_drawn = not _pop.is_empty()
		queue_redraw()


## The critters to show a bubble for just now, nearest first.
func _wanted() -> Array:
	var out: Array = []
	var cam := get_viewport().get_camera_3d()
	if player == null or cam == null or not is_visible_in_tree() or player.has_overlay_open() \
			or (hud and not hud.visible):
		return out
	var near: Array = []
	for n in get_tree().get_nodes_in_group("critters"):
		var c := n as Critter
		if c == null or c.hint == "" or not c.is_visible_in_tree():
			continue
		var at := c.hint_point()
		if cam.is_position_behind(at):
			continue
		near.append([at.distance_squared_to(cam.global_position), c])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for n in get_tree().get_nodes_in_group("wishes"):
		if not cam.is_position_behind(n.hint_point()):
			near.push_front([0.0, n])
	for k in mini(MOST, near.size()):
		out.append(near[k][1])
	return out


## Which button on screen a hint means ("" if none): see TouchControls.nudge.
static func button_of(hint: String) -> String:
	if hint == "meow":
		return "meow"
	if hint.begins_with("emote:"):
		return "emote"
	if hint.begins_with("time:"):
		return "sky"
	return ""


## The button picture for a hint (TouchControls.draw_button_picture), "" for the ones
## drawn here (a sea friend, the emote petal, all 99).
static func picture_of(hint: String, at := "") -> String:
	match hint:
		"meow":
			return "meow"
		"sit":
			return "act%d" % Interactable.Icon.SIT
		"pet":
			return "act%d" % Interactable.Icon.HEART
		"nap":
			return "act%d" % Interactable.Icon.SLEEP
		"play":
			match at:
				"near:SwingSet":
					return "act%d" % Interactable.Icon.SWING
				"near:Roundabout":
					return "act%d" % Interactable.Icon.SPIN
				"near:DanceStage":
					return "act%d" % Interactable.Icon.MUSIC
				"near:Trampoline":
					return "jump"
			return "act%d" % Interactable.Icon.SLIDE
		"time:day":
			return "sky0"
		"time:sunset":
			return "sky1"
		"time:night":
			return "sky2"
	return ""


func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var view := size
	for c: Variant in _pop.keys():
		if not is_instance_valid(c):
			continue
		var cr := c as Node3D
		var at: Vector3 = cr.call("hint_point")
		if cam.is_position_behind(at):
			continue
		var p := cam.unproject_position(at)
		var d := cam.global_position.distance_to(at)
		var r := lerpf(R_NEAR, R_FAR, clampf((d - 3.0) / 12.0, 0.0, 1.0)) * UiTheme.ease_out_back(clampf(float(_pop[c]), 0.0, 1.0))
		if r < 8.0:
			continue
		var bob := sin(_t * 2.2 + float(cr.get_instance_id() % 7)) * 4.0
		var bc := p + Vector2(0.0, -r - 16.0 + bob)
		bc.x = clampf(bc.x, r + MARGIN, view.x - r - MARGIN)
		bc.y = clampf(bc.y, TOP + r, view.y - r - MARGIN)
		_bubble(bc, r, p)
		_picture(str(_kind.get(c, "")), str((cr as Critter).rule.get("at", "")) if cr is Critter else "", bc, r * 0.74)


## A round speech bubble with its little tail pointing down at the critter.
func _bubble(c: Vector2, r: float, tip: Vector2) -> void:
	var to := tip - c
	var dir := to.normalized() if to.length() > r * 1.05 else Vector2.DOWN
	var reach := clampf(to.length(), r * 1.2, r * 1.42)
	var across := Vector2(-dir.y, dir.x) * r * 0.34
	var base := c + dir * r * 0.7
	var tail := PackedVector2Array([base + across, base - across, c + dir * reach])
	var shadow := Color(0.20, 0.10, 0.36, 0.20)
	UiTheme.draw_disc(self, c + Vector2(0, 5), r + 2.0, shadow)
	draw_colored_polygon(PackedVector2Array([tail[0] + Vector2(0, 5), tail[1] + Vector2(0, 5), tail[2] + Vector2(0, 5)]), shadow)
	var paper := Color(1.0, 0.98, 0.95)
	draw_colored_polygon(tail, paper)
	UiTheme.draw_disc(self, c, r, paper)
	draw_arc(c, r - 2.0, 0.0, TAU, 48, Color(UiTheme.LAVENDER, 0.85), 4.0, true)
	# (The rim stops where the tail joins on.)
	draw_line(base + across * 0.86, base - across * 0.86, paper, 6.0, true)


## What to do, inside the bubble: `s` is the picture's radius.
func _picture(hint: String, at: String, c: Vector2, s: float) -> void:
	var k := fmod(_t, 1.5) / 1.5
	var press := smoothstep(0.30, 0.42, k) * (1.0 - smoothstep(0.62, 0.76, k))
	var squash := 1.0 - 0.07 * press
	var pic := picture_of(hint, at)
	var tap := Vector2.INF
	if pic != "" and controls:
		controls.draw_button_picture(self, pic, c, s * squash)
		tap = c + Vector2(s * 0.3, s * 0.34)
	elif hint.begins_with("emote:"):
		# The emote's own petal, and the emote button (to open the wheel) at its side.
		var id := hint.substr(6)
		UiTheme.draw_gloss_circle(self, c, s * squash, EmoteWheel.color_of(id), Color.WHITE)
		var side := 74.0 * 0.85 * s / 54.0 * squash
		if not UiPuff.draw(self, "emote_" + id, c + Vector2(0, -2.0), side, 62.0, func(ci: CanvasItem, p: Vector2, sc: float) -> void: EmoteWheel.draw_emote_icon(ci, id, p, sc, Color.WHITE)):
			EmoteWheel.draw_emote_icon(self, id, c, 0.85 * s / 54.0, Color.WHITE)
		var badge := c + Vector2(-s * 0.82, s * 0.7)
		if controls:
			controls.draw_button_picture(self, "emote", badge, s * 0.42)
		tap = badge + Vector2(s * 0.1, s * 0.12)
	elif hint == "ride":
		UiTheme.draw_gloss_circle(self, c, s, UiTheme.AQUA, Color.WHITE)
		_sea_friend(c + Vector2(0, -s * 0.08 + sin(_t * 3.0) * s * 0.05), s * 0.62)
	elif hint == "all":
		UiTheme.draw_gloss_circle(self, c, s, UiTheme.CORAL, Color.WHITE)
		KidUi.draw_icon(self, "heart", c + Vector2(0, -s * 0.18), s * 0.5, Color.WHITE)
		UiTheme.draw_puffy(self, c + Vector2(-s, s * 0.62), "99", HORIZONTAL_ALIGNMENT_CENTER, s * 2.0, int(s * 0.62), Color.WHITE, UiTheme.CORAL.darkened(0.4), {"shadow": 0.0})
	if tap != Vector2.INF and controls:
		controls.draw_tap_hand(self, tap, s * 1.6, press)


## A dolphin leaping over a wave: a sea friend will come if she swims out to it.
func _sea_friend(c: Vector2, s: float) -> void:
	var t := UiStage.shot("ride:%s:%s" % [Game.selected_ride, Game.selected_ride_skin])
	if t:
		var side := Vector2.ONE * s * 2.64
		var at := c - side * 0.5
		draw_texture_rect(t, Rect2(at + Vector2(0, 3), side), false, Color(0.08, 0.15, 0.40, 0.32))
		draw_texture_rect(t, Rect2(at, side), false)
	else:
		var w := Color(1, 1, 1, 0.97)
		var body := PackedVector2Array()
		for i in 25:
			var a := TAU * float(i) / 24.0
			body.append(c + Vector2(cos(a) * s * 0.95, sin(a) * s * 0.42).rotated(-0.3))
		draw_colored_polygon(body, w)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.15, -s * 0.32), c + Vector2(s * 0.12, -s * 0.9), c + Vector2(s * 0.3, -s * 0.38)]), w)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.78, s * 0.2), c + Vector2(-s * 1.2, -s * 0.2), c + Vector2(-s * 1.12, s * 0.62)]), w)
		UiTheme.draw_disc(self, c + Vector2(s * 0.52, -s * 0.26), s * 0.1, INK)
	for kk in 2:
		var pts := PackedVector2Array()
		for i in 13:
			var u := float(i) / 12.0
			pts.append(c + Vector2((u - 0.5) * s * 2.2, s * (0.78 + kk * 0.34) + sin(u * TAU * 1.5 + _t * 3.0) * s * 0.1))
		draw_polyline(pts, Color(1, 1, 1, 0.9 - kk * 0.3), s * 0.16, true)

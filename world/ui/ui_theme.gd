class_name UiTheme
extends RefCounted
## Shared "Storybook Glass" visual language for Whisker Isles:
## crisp rounded typography, frosted glass pills, glossy tactile circular
## buttons, and snappy spring easings. Zero per-frame allocations in _draw().

const CORAL := Color(0.96, 0.48, 0.54)
const MINT := Color(0.24, 0.78, 0.56)
const AQUA := Color(0.24, 0.76, 0.96)
const GOLD := Color(1.0, 0.80, 0.28)
const LAVENDER := Color(0.65, 0.50, 0.98)
const CREAM := Color(1.0, 0.97, 0.95, 0.94)
const INK := Color(0.24, 0.17, 0.30)
const GLASS_DARK := Color(0.14, 0.10, 0.24, 0.56)
const GLASS_LIGHT := Color(1.0, 0.98, 0.99, 0.92)
const WHITE_RIM := Color(1.0, 1.0, 1.0, 0.78)

static var _font_bold: Font
static var _font_reg: Font
static var _box_cache: Dictionary = {}


static func font_bold() -> Font:
	if _font_bold == null:
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray(["Quicksand", "Nunito", "Fredoka", "Rubik", "Segoe UI", "Roboto", "sans-serif"])
		sf.font_weight = 700
		sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
		sf.oversampling = 2.0
		_font_bold = sf
	return _font_bold


static func font_regular() -> Font:
	if _font_reg == null:
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray(["Quicksand", "Nunito", "Fredoka", "Rubik", "Segoe UI", "Roboto", "sans-serif"])
		sf.font_weight = 500
		sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
		sf.oversampling = 2.0
		_font_reg = sf
	return _font_reg


static func ease_out_back(t: float) -> float:
	var u := clampf(t, 0.0, 1.0)
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(u - 1.0, 3.0) + c1 * pow(u - 1.0, 2.0)


## Closes an overlay smoothly: it stops taking input at once, fades and
## shrinks a touch, then its layer is freed. Callers can treat it as closed.
static func dismiss(layer: Node, ctl: Control, secs := 0.18) -> void:
	if ctl == null or not is_instance_valid(ctl) or not ctl.is_inside_tree():
		if layer and is_instance_valid(layer):
			layer.queue_free()
		return
	# No taps reach it (or its buttons) while it fades.
	ctl.propagate_call("set", ["mouse_filter", Control.MOUSE_FILTER_IGNORE])
	ctl.pivot_offset = ctl.size * 0.5
	var tw := ctl.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(ctl, "modulate:a", 0.0, secs)
	tw.tween_property(ctl, "scale", Vector2.ONE * 0.94, secs)
	var target: Node = layer if layer and is_instance_valid(layer) else ctl
	tw.chain().tween_callback(target.queue_free)
## Display cutout / rounded-corner safe margins (left, top, right, bottom) in
## viewport coordinates. Returns Vector4.ZERO on desktop and headless runs.
static func safe_margins(vp: Viewport) -> Vector4:
	if vp == null or Engine.is_editor_hint() or DisplayServer.get_name() == "headless":
		return Vector4.ZERO
	var win := Vector2(DisplayServer.window_get_size())
	if win.x <= 0.0 or win.y <= 0.0:
		return Vector4.ZERO
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return Vector4.ZERO
	var vsz := vp.get_visible_rect().size
	var sx := vsz.x / win.x
	var sy := vsz.y / win.y
	return Vector4(
		clampf(float(safe.position.x) * sx, 0.0, 96.0),
		clampf(float(safe.position.y) * sy, 0.0, 96.0),
		clampf((win.x - float(safe.end.x)) * sx, 0.0, 96.0),
		clampf((win.y - float(safe.end.y)) * sy, 0.0, 96.0))


static func make_stylebox(bg: Color, border: Color, radius := 20, border_w := 2, shadow := 10, shadow_off := Vector2(0, 4)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border_w)
	sb.border_color = border
	if shadow > 0:
		sb.shadow_color = Color(0.12, 0.08, 0.22, 0.24)
		sb.shadow_size = shadow
		sb.shadow_offset = shadow_off
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.2
	return sb


## Draws an antialiased rounded glass rectangle with optional border & drop shadow.
## Reuses cached StyleBoxFlat instances so _draw() allocates nothing per frame.
static func draw_glass_rect(canvas: CanvasItem, rect: Rect2, bg: Color, border := WHITE_RIM,
		radius := 20, shadow := 10, border_w := 2) -> void:
	if rect.size.x <= 1.0 or rect.size.y <= 1.0:
		return
	var key := "%s|%s|%d|%d|%d" % [bg.to_html(true), border.to_html(true), radius, border_w, shadow]
	var sb: StyleBoxFlat = _box_cache.get(key)
	if sb == null:
		sb = make_stylebox(bg, border, radius, border_w, shadow)
		if _box_cache.size() > 160:
			_box_cache.clear()
		_box_cache[key] = sb
	sb.draw(canvas.get_canvas_item(), rect)
	# Glossy top sheen so glass pills read as rounded, not flat.
	if rect.size.y >= 26.0 and bg.a > 0.2:
		var bright := bg.get_luminance() > 0.6
		var sheen_a := (0.30 if bright else 0.10) * minf(1.0, bg.a * 1.3)
		var inset := float(border_w) + 2.0
		var skey := "sheen|%d|%.3f" % [radius, sheen_a]
		var sh: StyleBoxFlat = _box_cache.get(skey)
		if sh == null:
			sh = StyleBoxFlat.new()
			sh.bg_color = Color(1, 1, 1, sheen_a)
			sh.set_corner_radius_all(maxi(radius - int(inset), 2))
			sh.corner_radius_bottom_left = maxi(int(radius * 0.5), 2)
			sh.corner_radius_bottom_right = maxi(int(radius * 0.5), 2)
			sh.anti_aliasing = true
			_box_cache[skey] = sh
		sh.draw(canvas.get_canvas_item(), Rect2(rect.position + Vector2(inset, inset), Vector2(rect.size.x - inset * 2.0, minf(rect.size.y * 0.42, 20.0 + float(radius) * 0.8))))


## A chunky storybook panel / button skin (see StoryBox). `opts` keys:
## border_w, shadow, sheen, stitch (Color), stitch_inset, dots (Color), glow (Color),
## lip (Color), pressed (bool), ring_only (bool), margin (content margin; the lip is
## added below it).
static func story_box(fill: Color, border := Color.WHITE, radius := 22, depth := 6.0, opts := {}) -> StoryBox:
	var sb := StoryBox.new()
	sb.fill = fill
	sb.border = border
	sb.radius = radius
	sb.depth = depth
	sb.border_w = int(opts.get("border_w", 3))
	sb.shadow = int(opts.get("shadow", 12))
	sb.sheen = float(opts.get("sheen", 0.32 if fill.get_luminance() > 0.6 else 0.22))
	sb.stitch = opts.get("stitch", Color(0, 0, 0, 0))
	sb.stitch_inset = float(opts.get("stitch_inset", 9.0))
	sb.dots = opts.get("dots", Color(0, 0, 0, 0))
	sb.glow = opts.get("glow", Color(0, 0, 0, 0))
	sb.lip = opts.get("lip", Color(0, 0, 0, 0))
	sb.pressed = bool(opts.get("pressed", false))
	sb.ring_only = bool(opts.get("ring_only", false))
	var m := float(opts.get("margin", 14.0))
	sb.content_margin_left = m
	sb.content_margin_right = m
	sb.content_margin_top = m + (depth * 0.7 if sb.pressed else 0.0)
	sb.content_margin_bottom = m + (depth * 0.3 if sb.pressed else depth)
	return sb.build()


## Text colour that reads on `fill` (ink on pale fills, white on rich ones).
static func text_on(fill: Color) -> Color:
	return INK if fill.get_luminance() > 0.66 else Color.WHITE


## Skins a Button as a squishy storybook button: lip, sheen, hover glow,
## press-in, a gold gamepad focus ring and sticker-style text.
## `opts`: radius, depth, border, font_size, margin, shadow, stitch (bool).
static func style_button(b: Button, fill: Color, opts := {}) -> void:
	var radius := int(opts.get("radius", 22))
	var depth := float(opts.get("depth", 6.0))
	var border: Color = opts.get("border", Color.WHITE)
	var m := float(opts.get("margin", 8.0))
	var stitch_col := Color(1, 1, 1, 0.45) if bool(opts.get("stitch", false)) else Color(0, 0, 0, 0)
	var base := {"margin": m, "shadow": int(opts.get("shadow", 8)), "stitch": stitch_col, "stitch_inset": float(opts.get("stitch_inset", 6.0))}
	b.add_theme_stylebox_override("normal", story_box(fill, border, radius, depth, base))
	var hov := base.duplicate()
	hov.glow = Color(1, 0.96, 0.78, 0.38)
	b.add_theme_stylebox_override("hover", story_box(fill.lightened(0.10), border, radius, depth, hov))
	var prs := base.duplicate()
	prs.pressed = true
	b.add_theme_stylebox_override("pressed", story_box(fill.darkened(0.04), border, radius, depth, prs))
	b.add_theme_stylebox_override("hover_pressed", story_box(fill.darkened(0.04), border, radius, depth, prs))
	var dis := base.duplicate()
	var grey := Color(0.84, 0.85, 0.89, 0.95).lerp(fill, 0.15)
	b.add_theme_stylebox_override("disabled", story_box(grey, Color(1, 1, 1, 0.7), radius, depth * 0.5, dis))
	b.add_theme_stylebox_override("focus", story_box(fill, GOLD, radius, depth, {"ring_only": true}))
	b.add_theme_font_override("font", font_bold())
	if opts.has("font_size"):
		b.add_theme_font_size_override("font_size", int(opts.font_size))
	var fg := text_on(fill)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, fg)
	b.add_theme_color_override("font_disabled_color", Color(0.50, 0.50, 0.58))
	if fg == Color.WHITE:
		b.add_theme_color_override("font_outline_color", Color(fill.darkened(0.45), 0.85))
		b.add_theme_constant_override("outline_size", 6)


## Draws a StoryBox look from inside a _draw() (cached per style).
static func draw_story_rect(canvas: CanvasItem, rect: Rect2, fill: Color, border := Color.WHITE,
		radius := 22, depth := 6.0, opts := {}) -> void:
	if rect.size.x <= 2.0 or rect.size.y <= 2.0:
		return
	var key := "story|%s|%s|%d|%.1f|%s" % [fill.to_html(true), border.to_html(true), radius, depth, str(opts)]
	var sb: StyleBox = _box_cache.get(key)
	if sb == null:
		sb = story_box(fill, border, radius, depth, opts)
		if _box_cache.size() > 160:
			_box_cache.clear()
		_box_cache[key] = sb
	sb.draw(canvas.get_canvas_item(), rect)


## Little round gamepad glyph badge: A green, B red, X blue, Y gold, others slate.
## "up" / "down" / "left" / "right" draw a tiny D-pad with that arm lit.
static func draw_pad_badge(canvas: CanvasItem, c: Vector2, glyph: String, r := 14.0) -> void:
	var col := Color(0.36, 0.38, 0.50)
	match glyph:
		"A": col = Color(0.26, 0.78, 0.44)
		"B": col = Color(0.94, 0.30, 0.34)
		"X": col = Color(0.24, 0.56, 0.96)
		"Y": col = Color(0.96, 0.74, 0.16)
	canvas.draw_circle(c + Vector2(0, 2), r + 1.0, Color(0.08, 0.05, 0.16, 0.35))
	canvas.draw_circle(c, r, col)
	canvas.draw_arc(c, r, 0.0, TAU, 20, Color.WHITE, 2.0, true)
	if glyph in ["up", "down", "left", "right"]:
		var arm := r * 0.36
		var reach := r * 0.62
		var w := Color(1, 1, 1, 0.45)
		canvas.draw_rect(Rect2(c - Vector2(arm * 0.5, reach), Vector2(arm, reach * 2.0)), w)
		canvas.draw_rect(Rect2(c - Vector2(reach, arm * 0.5), Vector2(reach * 2.0, arm)), w)
		var dirs := {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}
		var d: Vector2 = dirs[glyph]
		var tip := c + d * (reach + 1.5)
		var side := Vector2(-d.y, d.x) * arm * 0.95
		canvas.draw_colored_polygon(PackedVector2Array([tip, c + d * arm * 0.3 + side, c + d * arm * 0.3 - side]), Color.WHITE)
		return
	var fs := int(r * (1.05 if glyph.length() == 1 else 0.72))
	canvas.draw_string(font_bold(), c + Vector2(-r, fs * 0.36), glyph, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color.WHITE)


## Draws a title ribbon banner (folded tails, glossy body, outlined text).
static func draw_ribbon(canvas: CanvasItem, rect: Rect2, text: String, col: Color, font_size := 28) -> void:
	var tail := minf(34.0, rect.size.y * 0.8)
	var drop := 10.0
	var dark := col.darkened(0.32)
	for side: float in [-1.0, 1.0]:
		var x0 := rect.position.x if side < 0.0 else rect.end.x
		var y0 := rect.position.y + drop
		var y1 := rect.end.y + drop
		var out := x0 + side * tail
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(x0 - side * 6.0, y0), Vector2(out, y0), Vector2(out - side * tail * 0.42, (y0 + y1) * 0.5),
			Vector2(out, y1), Vector2(x0 - side * 6.0, y1)]), dark)
		# Little fold shadow where the tail tucks behind.
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(x0, rect.end.y - 2.0), Vector2(x0 - side * 6.0, rect.end.y - 2.0), Vector2(x0, rect.end.y + drop)]), dark.darkened(0.35))
	draw_story_rect(canvas, rect, col, Color.WHITE, int(minf(16.0, rect.size.y * 0.4)), 0.0, {"shadow": 6, "stitch": Color(1, 1, 1, 0.5), "stitch_inset": 6.0})
	var fb := font_bold()
	var ty := rect.position.y + rect.size.y * 0.5 + font_size * 0.36
	var tc := text_on(col)
	if tc == Color.WHITE:
		canvas.draw_string_outline(fb, Vector2(rect.position.x, ty), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, 7, Color(col.darkened(0.5), 0.9))
	canvas.draw_string(fb, Vector2(rect.position.x, ty), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, tc)


## Draws a glossy tactile circular button (soft shadow, fill, top sheen, crisp rim).
static func draw_gloss_circle(canvas: CanvasItem, c: Vector2, r: float, fill: Color,
		border := Color(1, 1, 1, 0.88), pressed := false, halo_alpha := 0.0, depth := -1.0) -> void:
	if halo_alpha > 0.01:
		canvas.draw_circle(c, r + 9.0, Color(fill.r, fill.g, fill.b, halo_alpha * 0.35))
		canvas.draw_circle(c, r + 5.0, Color(1.0, 1.0, 1.0, halo_alpha * 0.25))
	# Chunky lip: a darker twin under the disc, so it reads as a raised button.
	var d := clampf(r * 0.08, 2.0, 6.0) if depth < 0.0 else depth
	if pressed:
		d *= 0.35
	# Soft drop shadow.
	canvas.draw_circle(c + Vector2(0.0, d + 3.0), r + 1.5, Color(0.10, 0.06, 0.18, 0.24))
	if d > 0.5:
		canvas.draw_circle(c + Vector2(0.0, d), r, Color(fill.darkened(0.32), maxf(fill.a, 0.7)))
	# Main colored disc.
	var base := fill.darkened(0.06) if pressed else fill
	canvas.draw_circle(c, r, base)
	# Soft lower shade for a rounded, candy-like body.
	canvas.draw_circle(c + Vector2(0.0, r * 0.18), r * 0.80, Color(fill.darkened(0.10), base.a * 0.35))
	# Subtle upper-half glossy highlight crescent.
	var shine_pts := PackedVector2Array()
	var rx := r * 0.72
	var ry := r * 0.42
	var sc := c + Vector2(0.0, -r * 0.34)
	for i in 16:
		var a := TAU * float(i) / 16.0
		shine_pts.append(sc + Vector2(cos(a) * rx, sin(a) * ry))
	canvas.draw_colored_polygon(shine_pts, Color(1.0, 1.0, 1.0, 0.22 if not pressed else 0.12))
	# Crisp outer rim.
	canvas.draw_arc(c, r, 0.0, TAU, 44, border, 3.0 if r >= 48.0 else 2.5, true)

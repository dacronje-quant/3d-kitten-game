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
static var _font_gloss: Font
static var _font_shade: Font
static var _box_cache: Dictionary = {}


## "Whisker Round", the game's own lettering (see WhiskerGlyphs). Characters it
## doesn't have fall back to the device's font.
static func font_bold() -> Font:
	if _font_bold == null:
		_font_bold = _whisker("whisker_bold", 700)
	return _font_bold


static func font_regular() -> Font:
	if _font_reg == null:
		_font_reg = _whisker("whisker_regular", 500)
	return _font_reg


static func _whisker(file: String, weight: int) -> Font:
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Nunito", "Quicksand", "Segoe UI", "Roboto", "sans-serif"])
	sf.font_weight = weight
	sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	var path := "res://world/ui/fonts/%s.res" % file
	var f := load(path) as FontFile if ResourceLoader.exists(path) else null
	if f == null:
		return sf
	f.fallbacks = [sf]
	return f


## Dresses a name tag or note floating in the world in the game's lettering. It
## fades away far off (no clutter) and right in front of the camera (no giant
## letters across the screen).
static func tag3d(l: Label3D, metres := 0.26, far := 34.0) -> void:
	l.font = font_bold()
	l.font_size = 64
	l.outline_size = 20
	l.pixel_size = metres / 64.0 * 1.35
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	l.visibility_range_begin = 6.0
	l.visibility_range_begin_margin = 1.2
	l.visibility_range_end = far
	l.visibility_range_end_margin = 8.0
	l.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


# ---------------------------------------------------------------------------
# Puffy lettering
# ---------------------------------------------------------------------------

## Title text that looks like inflated jelly sweets: it stands on a thick side,
## is shaded underneath and catches a highlight along the top of every stroke.
## Works like draw_string (same baseline), for any text, size and colour.
##
## `opts`: depth (side thickness in px), outline (px), sticker (white rim),
## shadow (0..1), gloss (0..1), side (Color of the thick side).
static func draw_puffy(canvas: CanvasItem, pos: Vector2, text: String, align: HorizontalAlignment,
		w: float, fs: int, face := Color.WHITE, edge := Color(0.30, 0.16, 0.46), opts := {}) -> void:
	if text == "":
		return
	var fb := font_bold()
	var a := face.a
	var depth := float(opts.get("depth", clampf(fs * 0.11, 1.0, 12.0)))
	var ol := int(opts.get("outline", clampi(roundi(fs * 0.20), 3, 22)))
	var side: Color = opts.get("side", edge.darkened(0.30))
	edge.a = a
	side.a = a
	var sh := float(opts.get("shadow", 0.30)) * a
	if sh > 0.0:
		canvas.draw_string_outline(fb, pos + Vector2(0, depth + fs * 0.07), text, align, w, fs, ol + 4, Color(0.08, 0.04, 0.16, sh * 0.5))
		canvas.draw_string_outline(fb, pos + Vector2(0, depth + fs * 0.04), text, align, w, fs, ol, Color(0.08, 0.04, 0.16, sh))
	if bool(opts.get("sticker", false)):
		for k in 2:
			canvas.draw_string_outline(fb, pos + Vector2(0, depth * (1 - k)), text, align, w, fs, ol + maxi(5, roundi(fs * 0.16)), Color(1, 1, 1, a))
	# The thick side: the outline swept straight down.
	var steps := maxi(1, int(ceil(depth / 1.6)))
	for k in range(steps, 0, -1):
		canvas.draw_string_outline(fb, pos + Vector2(0, depth * float(k) / steps), text, align, w, fs, ol, side)
	canvas.draw_string_outline(fb, pos, text, align, w, fs, ol, edge)
	canvas.draw_string(fb, pos, text, align, w, fs, face)
	if fs < 15 or not (fb is FontFile):
		return
	if _font_gloss == null:
		_font_gloss = _whisker("whisker_gloss", 700)
		_font_shade = _whisker("whisker_shade", 700)
	if _font_gloss is FontFile:
		canvas.draw_string(_font_shade, pos, text, align, w, fs, Color(edge, a * 0.30))
		canvas.draw_string(_font_gloss, pos, text, align, w, fs, Color(1, 1, 1, a * float(opts.get("gloss", 0.85 if face.get_luminance() < 0.92 else 0.0))))


## Puffy text drawn by an ordinary Label or Button in place of its own flat text
## (it keeps its `text`, its size and its layout). `cols` is a Callable returning
## [face, edge, opts] each time it draws.
static func puff_control(c: Control, fs: int, cols: Callable) -> void:
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color", "font_outline_color", "font_shadow_color"]:
		c.add_theme_color_override(k, Color(0, 0, 0, 0))
	c.add_theme_constant_override("outline_size", 0)
	c.set_meta("puff", [fs, cols])
	if not c.has_meta("puff_on"):
		c.set_meta("puff_on", true)
		c.draw.connect(_draw_puffed.bind(c))
	c.queue_redraw()


static func _draw_puffed(c: Control) -> void:
	var m: Array = c.get_meta("puff")
	var fs: int = m[0]
	var look: Array = (m[1] as Callable).call()
	var txt := str(c.get("text"))
	if txt == "":
		return
	var fb := font_bold()
	if c is Button:
		var b := c as Button
		var sb := b.get_theme_stylebox("normal")
		var dy := 0.0
		var depth := (sb as StoryBox).depth if sb is StoryBox else 0.0
		if b.is_pressed() or b.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]:
			dy = depth * 0.7
		var box := Rect2(Vector2.ZERO, b.size - Vector2(0, depth))
		# Long labels shrink a little rather than spill over the rim.
		var tw := fb.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var room := box.size.x - 22.0
		if tw > room and room > 10.0:
			fs = maxi(10, int(fs * room / tw))
		draw_puffy(c, Vector2(0, box.size.y * 0.5 + fs * 0.35 + dy), txt, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, fs, look[0], look[1], look[2])
		return
	var l := c as Label
	if l == null:
		return
	var lines := txt.split("\n")
	var lh := fs * 1.28
	var y0 := fs * 0.98
	if l.vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
		y0 = l.size.y * 0.5 - lh * lines.size() * 0.5 + fs * 0.98
	for i in lines.size():
		draw_puffy(c, Vector2(0, y0 + lh * i), lines[i], l.horizontal_alignment, l.size.x if l.horizontal_alignment != HORIZONTAL_ALIGNMENT_LEFT else -1.0, fs, look[0], look[1], look[2])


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
	var key := hash([bg, border, radius, border_w, shadow])
	var sb: StyleBoxFlat = _box_cache.get(key)
	if sb == null:
		sb = make_stylebox(bg, border, radius, border_w, shadow)
		if _box_cache.size() > 160:
			_box_cache.clear()
		_box_cache[key] = sb
	sb.draw(canvas.get_canvas_item(), rect)
	# Shaded like a glass capsule: gloss over the top, a glow along the bottom.
	if rect.size.y >= 12.0 and bg.a > 0.2:
		var bright := bg.get_luminance() > 0.6
		var k := minf(1.0, bg.a * 1.3)
		var ci := canvas.get_canvas_item()
		var inner := rect.grow(-float(border_w) - 1.0)
		var rr := maxf(float(radius - border_w), 2.0)
		StoryBox._shade(ci, inner, rr, Color(0, 0, 0, 0.0), Color(1, 1, 1, (0.20 if bright else 0.13) * k), 0.62, 1.0)
		var gh := minf(inner.size.y * 0.46, 18.0 + rr * 0.7)
		StoryBox._shade(ci, Rect2(inner.position + Vector2(2, 1), Vector2(maxf(inner.size.x - 4.0, 2.0), gh)), maxf(rr - 2.0, 2.0),
			Color(1, 1, 1, (0.60 if bright else 0.34) * k), Color(1, 1, 1, (0.12 if bright else 0.05) * k), 0.0, 1.0, maxf(rr * 0.5, 2.0))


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
	var fs := int(opts.get("font_size", b.get_theme_font_size("font_size")))
	b.add_theme_font_size_override("font_size", fs)
	# Pale buttons carry their words in a deep shade of themselves, rich ones in white.
	var pale := fill.get_luminance() > 0.74
	var look := [Color.WHITE, fill.darkened(0.52), {"shadow": 0.18}]
	if pale:
		look = [fill.darkened(0.62) if fill.s > 0.12 else Color(0.42, 0.34, 0.56), Color.WHITE, {"depth": 1.0, "outline": clampi(roundi(fs * 0.16), 3, 6), "shadow": 0.0, "side": fill.darkened(0.12), "gloss": 0.35}]
	var off := [Color(0.55, 0.53, 0.64), Color(1, 1, 1, 0.9), {"depth": 1.0, "outline": 3, "shadow": 0.0, "side": Color(0.80, 0.79, 0.86), "gloss": 0.0}]
	puff_control(b, fs, func() -> Array: return off if b.disabled else look)


## Draws a StoryBox look from inside a _draw() (cached per style).
static func draw_story_rect(canvas: CanvasItem, rect: Rect2, fill: Color, border := Color.WHITE,
		radius := 22, depth := 6.0, opts := {}) -> void:
	if rect.size.x <= 2.0 or rect.size.y <= 2.0:
		return
	var key := hash([fill, border, radius, depth, opts])
	var sb: StyleBox = _box_cache.get(key)
	if sb == null:
		sb = story_box(fill, border, radius, depth, opts)
		if _box_cache.size() > 160:
			_box_cache.clear()
		_box_cache[key] = sb
	sb.draw(canvas.get_canvas_item(), rect)


## A glossy tube: the empty groove, then the coloured part up to `frac`.
static func draw_tube(canvas: CanvasItem, bar: Rect2, frac: float, col: Color) -> void:
	var rad := int(bar.size.y * 0.5)
	draw_glass_rect(canvas, bar, Color(0.06, 0.03, 0.16, 0.55), Color(1, 1, 1, 0.40), rad, 0, 2)
	var w := bar.size.x * clampf(frac, 0.0, 1.0)
	if w > bar.size.y * 0.7:
		draw_story_rect(canvas, Rect2(bar.position + Vector2(2, 2), Vector2(w - 4.0, bar.size.y - 4.0)), col, col.lerp(Color.WHITE, 0.45), rad - 2, 0.0, {"shadow": 0, "border_w": 1, "sheen": 0.45})


## The size at which `text` fits `room` (never bigger than `fs`).
static func fit_size(text: String, fs: int, room: float) -> int:
	var w := font_bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	return fs if w <= room else maxi(10, int(fs * room / w))


## Little round gamepad glyph badge: A green, B red, X blue, Y gold, others slate.
## "up" / "down" / "left" / "right" draw a tiny D-pad with that arm lit.
static func draw_pad_badge(canvas: CanvasItem, c: Vector2, glyph: String, r := 14.0) -> void:
	var col := Color(0.36, 0.38, 0.50)
	match glyph:
		"A": col = Color(0.26, 0.78, 0.44)
		"B": col = Color(0.94, 0.30, 0.34)
		"X": col = Color(0.24, 0.56, 0.96)
		"Y": col = Color(0.96, 0.74, 0.16)
	draw_gloss_circle(canvas, c, r, col, Color.WHITE)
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
	var fs := int(r * (1.15 if glyph.length() == 1 else 0.78))
	draw_puffy(canvas, c + Vector2(-r, fs * 0.36), glyph, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color.WHITE, col.darkened(0.5), {"shadow": 0.0, "depth": 1.0, "outline": maxi(2, int(r * 0.16))})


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
		# The tail catches a little light along its top edge.
		canvas.draw_line(Vector2(x0 - side * 4.0, y0 + 1.5), Vector2(out, y0 + 1.5), Color(1, 1, 1, 0.28), 2.5, true)
	draw_story_rect(canvas, rect, col, Color.WHITE, int(minf(16.0, rect.size.y * 0.4)), 4.0, {"shadow": 8, "stitch": Color(1, 1, 1, 0.45), "stitch_inset": 7.0})
	var ty := rect.position.y + rect.size.y * 0.5 + font_size * 0.34
	var tw := font_bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if tw > rect.size.x - 28.0:
		font_size = maxi(12, int(font_size * (rect.size.x - 28.0) / tw))
	draw_puffy(canvas, Vector2(rect.position.x, ty), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, Color.WHITE, col.darkened(0.55))


static var _dome: ImageTexture


## Light and shade of a smooth dome, lit from the upper left, to lay over a
## coloured disc: bright shoulder, dark lower edge with a little bounce light, and
## a wet highlight. (Made once, the first time it's needed.)
static func dome_tex() -> Texture2D:
	if _dome != null:
		return _dome
	var n := 160
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var light := Vector3(-0.42, -0.72, 0.62).normalized()
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE
			var r := p.length()
			if r >= 1.0:
				img.set_pixel(x, y, Color(1, 1, 1, 0))
				continue
			# Flattish top that rolls over near the edge.
			var slope := pow(r, 3.2) * 1.5
			var nrm := Vector3(p.x / maxf(r, 0.001) * slope, p.y / maxf(r, 0.001) * slope, 1.0).normalized()
			var lit := nrm.dot(light)
			var v := lit - 0.60
			var hi := clampf(v * 1.15, 0.0, 0.5)
			var lo := clampf(-v * 0.95, 0.0, 0.52)
			# Bounce light along the very bottom.
			lo *= 1.0 - 0.55 * smoothstep(0.80, 0.97, r) * clampf(p.y, 0.0, 1.0)
			# Curved gloss over the top half, and a hot spot.
			var gd := Vector2(p.x * 1.18, (p.y + 0.40) * 1.95).length()
			var gloss := (1.0 - smoothstep(0.80, 0.92, gd)) * lerpf(0.46, 0.06, clampf((p.y + 0.92) / 0.95, 0.0, 1.0))
			var spot := 1.0 - smoothstep(0.10, 0.17, Vector2((p.x + 0.46) * 0.75, (p.y + 0.56) * 1.25).rotated(0.62).length())
			var white := clampf(hi + gloss + spot * 0.85, 0.0, 0.95)
			var edge := 1.0 - smoothstep(0.975, 1.0, r)
			if white >= lo:
				img.set_pixel(x, y, Color(1, 1, 1, (white - lo) * edge))
			else:
				img.set_pixel(x, y, Color(0.10, 0.04, 0.24, (lo - white) * edge))
	img.fix_alpha_edges()
	img.generate_mipmaps()
	_dome = ImageTexture.create_from_image(img)
	return _dome


static var _disc: ImageTexture


## A filled round spot, as one textured quad: far cheaper than draw_circle with
## smooth edges, for things drawn by the dozen every frame.
static func draw_disc(canvas: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	if _disc == null:
		var n := 256
		var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				img.set_pixel(x, y, Color(1, 1, 1, clampf(126.5 - (Vector2(x, y) + Vector2(0.5, 0.5)).distance_to(Vector2(128, 128)), 0.0, 1.0)))
		img.generate_mipmaps()
		_disc = ImageTexture.create_from_image(img)
	var q := r * 256.0 / 252.0
	canvas.draw_texture_rect(_disc, Rect2(c - Vector2(q, q), Vector2(q, q) * 2.0), false, col)


const BACKDROP := """
shader_type canvas_item;
// Behind every menu: the game dims to a deep jewel colour, slow light rays turn
// behind the panel, and soft paw prints and sparkles drift up.
uniform vec4 tint : source_color = vec4(0.16, 0.10, 0.34, 1.0);
uniform vec4 glow : source_color = vec4(0.56, 0.62, 1.0, 1.0);
uniform float strength = 1.0;
uniform vec2 px = vec2(1600.0, 1000.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float paw(vec2 p) {
	float d = length(p * vec2(1.0, 1.15) - vec2(0.0, 0.10)) - 0.24;
	d = min(d, length(p - vec2(-0.30, -0.12)) - 0.095);
	d = min(d, length(p - vec2(-0.11, -0.30)) - 0.11);
	d = min(d, length(p - vec2(0.11, -0.30)) - 0.11);
	d = min(d, length(p - vec2(0.30, -0.12)) - 0.095);
	return d;
}
void fragment() {
	vec2 p = (UV - 0.5) * px / px.y;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float rays = smoothstep(0.25, 0.75, 0.5 + 0.5 * sin(ang * 14.0 + TIME * 0.22));
	rays *= smoothstep(1.05, 0.15, r);
	float mid = exp(-r * r * 2.6);
	vec3 col = mix(tint.rgb, glow.rgb, mid * 0.42 + rays * 0.13);
	float a = mix(0.66, 0.52, mid);
	// Drifting paws.
	vec2 g = p * 5.2 + vec2(0.0, TIME * 0.16);
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	float h = hash(id);
	float s = mix(0.8, 1.7, hash(id + 3.1));
	float t = (h - 0.5) * 1.4;
	f = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * (f - (vec2(hash(id + 7.0), hash(id + 9.0)) - 0.5) * 0.4) * s;
	float pw = (1.0 - smoothstep(0.0, 0.02, paw(f * 1.4))) * step(0.62, h);
	col += glow.rgb * pw * 0.16;
	a += pw * 0.05;
	// Twinkles.
	vec2 g2 = p * 11.0 + vec2(TIME * 0.05, TIME * 0.30);
	vec2 id2 = floor(g2);
	vec2 f2 = fract(g2) - 0.5;
	float h2 = hash(id2 + 41.0);
	float tw = max(0.0, sin(TIME * (1.0 + h2 * 2.0) + h2 * 40.0)) * step(0.80, h2);
	float star = max(0.0, 0.012 / (abs(f2.x * f2.y) * 14.0 + 0.012) - 0.12) * smoothstep(0.42, 0.0, length(f2));
	col += vec3(1.0, 0.96, 0.86) * star * tw * 0.7;
	a = clamp(a + star * tw * 0.5, 0.0, 0.94);
	// Corners fall away into shadow.
	a = mix(a, 0.80, smoothstep(0.55, 1.15, r) * 0.6);
	COLOR = vec4(col, a * strength * COLOR.a);
}
"""
static var _backdrop_sh: Shader


## The living backdrop behind a full-screen menu. Add it as the first child; it
## fills its parent and never takes a tap.
static func backdrop(glow := Color(0.56, 0.62, 1.0), strength := 1.0) -> ColorRect:
	if _backdrop_sh == null:
		_backdrop_sh = Shader.new()
		_backdrop_sh.code = BACKDROP
	var r := ColorRect.new()
	r.name = "Backdrop"
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = _backdrop_sh
	sm.set_shader_parameter("glow", glow)
	sm.set_shader_parameter("tint", Color(glow.r * 0.22 + 0.06, glow.g * 0.12 + 0.04, glow.b * 0.26 + 0.12))
	sm.set_shader_parameter("strength", strength)
	r.material = sm
	var fit := func() -> void: sm.set_shader_parameter("px", r.size.max(Vector2(64, 64)))
	r.resized.connect(fit)
	r.ready.connect(fit)
	return r


const GLINT := """
shader_type canvas_item;
// A band of light that sweeps across a button or a title every few seconds.
uniform vec2 px = vec2(200.0, 60.0);
uniform float radius = 22.0;
uniform float period = 3.6;
uniform float phase = 0.0;
void fragment() {
	vec2 p = UV * px;
	vec2 q = abs(p - px * 0.5) - px * 0.5 + radius;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	float mask = smoothstep(0.5, -1.5, d);
	float t = fract(TIME / period + phase);
	float x = mix(-0.3, 1.5, smoothstep(0.0, 0.32, t)) * (px.x + px.y) - px.y * 0.5;
	float b = p.x + p.y * 0.55 - x;
	float band = exp(-pow(b / (px.y * 0.34), 2.0)) * 0.55 + exp(-pow((b + px.y * 0.62) / (px.y * 0.10), 2.0)) * 0.35;
	COLOR = vec4(1.0, 1.0, 1.0, band * mask * COLOR.a);
}
"""
static var _glint_sh: Shader


## Lays a moving sheen over a control (a GO! button, a prize card).
static func add_glint(c: Control, radius := 22.0, depth := 6.0, period := 3.6) -> ColorRect:
	if _glint_sh == null:
		_glint_sh = Shader.new()
		_glint_sh.code = GLINT
	var r := ColorRect.new()
	r.name = "Glint"
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = _glint_sh
	sm.set_shader_parameter("radius", maxf(radius - 4.0, 2.0))
	sm.set_shader_parameter("period", period)
	sm.set_shader_parameter("phase", randf())
	r.material = sm
	c.add_child(r)
	var fit := func() -> void:
		r.position = Vector2(4, 4)
		r.size = (c.size - Vector2(8, 8 + depth)).max(Vector2(4, 4))
		sm.set_shader_parameter("px", r.size)
	c.resized.connect(fit)
	r.ready.connect(fit)
	return r


## The round coral "close" button every menu has in its corner.
static func close_button(r := 32.0) -> Button:
	var b := Button.new()
	b.name = "Close"
	b.custom_minimum_size = Vector2(r, r) * 2.0 + Vector2(8, 8)
	b.size = b.custom_minimum_size
	for k in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.draw.connect(func() -> void:
		var down := b.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]
		var c := b.size * 0.5 + (Vector2(0, 3) if down else Vector2.ZERO)
		if b.has_focus():
			b.draw_arc(c, r + 6.0, 0.0, TAU, 40, GOLD, 5.0, true)
		draw_close(b, c, r * (1.06 if b.is_hovered() and not down else 1.0), down))
	return b


## The look of that button, for menus that draw everything themselves.
static func draw_close(canvas: CanvasItem, c: Vector2, r: float, down := false) -> void:
	draw_gloss_circle(canvas, c, r, CORAL, Color.WHITE, down)
	var q := r * 0.34
	for k in 2:
		var off := Vector2(0, r * 0.09) if k == 0 else Vector2.ZERO
		var col := Color(CORAL.darkened(0.45), 0.8) if k == 0 else Color.WHITE
		canvas.draw_line(c + off + Vector2(-q, -q), c + off + Vector2(q, q), col, r * 0.20, true)
		canvas.draw_line(c + off + Vector2(q, -q), c + off + Vector2(-q, q), col, r * 0.20, true)
		for s: Vector2 in [Vector2(-q, -q), Vector2(q, q), Vector2(q, -q), Vector2(-q, q)]:
			canvas.draw_circle(c + off + s, r * 0.10, col)


## Panels land like a card tossed on a table: they swing in, overshoot and settle.
static func pop_in(c: Control, tilt := -0.05) -> void:
	c.modulate.a = 0.0
	c.scale = Vector2(0.82, 0.74)
	c.rotation = tilt
	# (Her panels only know their size once they're laid out.)
	var centre := func() -> void: c.pivot_offset = c.size * 0.5
	centre.call()
	c.resized.connect(centre)
	var tw := c.create_tween().set_parallel(true)
	tw.tween_property(c, "modulate:a", 1.0, 0.16)
	tw.tween_property(c, "scale:x", 1.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale:y", 1.0, 0.50).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "rotation", 0.0, 0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Draws a glossy tactile circular button (soft shadow, fill, top sheen, crisp rim).
static func draw_gloss_circle(canvas: CanvasItem, c: Vector2, r: float, fill: Color,
		border := Color(1, 1, 1, 0.88), pressed := false, halo_alpha := 0.0, depth := -1.0) -> void:
	if halo_alpha > 0.01:
		draw_disc(canvas, c, r + 9.0, Color(fill.r, fill.g, fill.b, halo_alpha * 0.35))
		draw_disc(canvas, c, r + 5.0, Color(1.0, 1.0, 1.0, halo_alpha * 0.25))
	# Chunky lip: a darker twin under the disc, so it reads as a raised button.
	var d := clampf(r * 0.08, 2.0, 6.0) if depth < 0.0 else depth
	if pressed:
		d *= 0.35
	# Soft drop shadow.
	draw_disc(canvas, c + Vector2(0.0, d + 3.0), r + 1.5, Color(0.10, 0.06, 0.18, 0.24))
	if d > 0.5:
		draw_disc(canvas, c + Vector2(0.0, d), r, Color(fill.darkened(0.32), maxf(fill.a, 0.7)))
	# Main colored disc, shaded like a dome of polished plastic.
	var base := fill.darkened(0.06) if pressed else fill
	draw_disc(canvas, c, r, base)
	var a := clampf(fill.a, 0.25, 1.0)
	canvas.draw_texture_rect(dome_tex(), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, a * (0.75 if pressed else 1.0)))
	# Crisp outer rim.
	canvas.draw_arc(c, r, 0.0, TAU, 44, border, 3.0 if r >= 48.0 else 2.5, true)

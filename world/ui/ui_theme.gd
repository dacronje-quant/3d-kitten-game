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


## Draws a glossy tactile circular button (soft shadow, fill, top sheen, crisp rim).
static func draw_gloss_circle(canvas: CanvasItem, c: Vector2, r: float, fill: Color,
		border := Color(1, 1, 1, 0.88), pressed := false, halo_alpha := 0.0) -> void:
	if halo_alpha > 0.01:
		canvas.draw_circle(c, r + 9.0, Color(fill.r, fill.g, fill.b, halo_alpha * 0.35))
		canvas.draw_circle(c, r + 5.0, Color(1.0, 1.0, 1.0, halo_alpha * 0.25))
	# Soft drop shadow.
	canvas.draw_circle(c + Vector2(0.0, 4.0 if not pressed else 2.0), r + 1.5, Color(0.10, 0.06, 0.18, 0.24))
	# Main colored disc.
	var base := fill.darkened(0.06) if pressed else fill
	canvas.draw_circle(c, r, base)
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

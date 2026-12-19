@tool
class_name StoryBox
extends StyleBox
## Chunky "storybook" panel / button skin used by every Whisker Isles menu.
##
## Instead of one flat rounded rectangle it stacks a few cheap layers so the
## panel reads like a squishy toy you could press:
##   soft drop shadow -> darker "lip" (the side of the button) -> body with a
##   crisp rim -> light-to-dark shading -> bevel (bright top edge, dark bottom
##   edge) -> curved gloss and a wet glint -> dashed felt stitching -> optional
##   polka-dot texture.
## `pressed` sinks the body into its lip. `ring_only` draws just a glowing
## outline (the gamepad focus ring).
##
## Make them with UiTheme.story_box() / UiTheme.style_button(); they build their
## inner StyleBoxFlats once, so drawing allocates nothing.

var fill := Color.WHITE
var border := Color.WHITE
var radius := 22
var border_w := 3
## Height of the darker lip under the body (0 = sits flat).
var depth := 6.0
## Lip colour; alpha 0 = a darker shade of `fill`.
var lip := Color(0, 0, 0, 0)
var shadow := 12
## Alpha of the glossy band across the top half.
var sheen := 0.30
## Dashed stitch colour (alpha 0 = no stitching) and how far in it runs.
var stitch := Color(0, 0, 0, 0)
var stitch_inset := 9.0
## Soft outer glow (hover); alpha 0 = none.
var glow := Color(0, 0, 0, 0)
## Polka-dot texture colour (alpha 0 = none).
var dots := Color(0, 0, 0, 0)
var pressed := false
## Draw only a glowing outline in `border` (focus ring).
var ring_only := false

var _sb_glow: StyleBoxFlat
var _sb_lip: StyleBoxFlat
var _sb_body: StyleBoxFlat
var _sb_sheen: StyleBoxFlat
var _sb_rim: StyleBoxFlat
var _sb_ring: StyleBoxFlat
var _sb_soft: StyleBoxFlat
var _sb_hi: StyleBoxFlat
var _sb_lo: StyleBoxFlat
var _sb_lip_shine: StyleBoxFlat


## Builds the inner layers. Call after changing any property.
func build() -> StoryBox:
	var lip_col := lip if lip.a > 0.0 else Color(fill.lerp(Color(0.23, 0.17, 0.40), 0.30), maxf(fill.a, 0.85))
	_sb_lip = _flat(lip_col, radius)
	_sb_lip.border_color = Color(border.lerp(Color(0.38, 0.33, 0.57), 0.28), border.a * 0.9)
	_sb_lip.set_border_width_all(border_w)
	if shadow > 0:
		# A tight contact shadow, and (below) a wide soft one that lifts it off the page.
		_sb_lip.shadow_color = Color(0.16, 0.11, 0.32, 0.19)
		_sb_lip.shadow_size = maxi(3, int(shadow * 0.45))
		_sb_lip.shadow_offset = Vector2(0, 3)
		_sb_soft = _flat(Color(0, 0, 0, 0), radius)
		_sb_soft.shadow_color = Color(0.16, 0.09, 0.29, 0.15)
		_sb_soft.shadow_size = int(shadow * 1.7)
		_sb_soft.shadow_offset = Vector2(0, 3.0 + shadow * 0.32)
	else:
		_sb_soft = null
	_sb_lip_shine = _flat(Color(0, 0, 0, 0), radius)
	_sb_lip_shine.draw_center = false
	_sb_lip_shine.border_color = Color(1, 1, 1, 0.22 if fill.get_luminance() > 0.6 else 0.14)
	_sb_lip_shine.border_width_bottom = 2
	_sb_body = _flat(fill, radius)
	_sb_body.border_color = border
	_sb_body.set_border_width_all(border_w)
	var inset := border_w + 2
	_sb_sheen = _flat(Color(1, 1, 1, sheen), maxi(radius - inset, 3))
	_sb_sheen.corner_radius_bottom_left = maxi(int(radius * 0.5), 3)
	_sb_sheen.corner_radius_bottom_right = maxi(int(radius * 0.5), 3)
	_sb_rim = _flat(Color(0, 0, 0, 0), maxi(radius - border_w - 1, 3))
	_sb_rim.draw_center = false
	_sb_rim.border_color = Color(1, 1, 1, 0.22)
	_sb_rim.set_border_width_all(1)
	# Bevel: the top edge catches the light, the bottom edge rolls away from it.
	var inner_r := maxi(radius - border_w, 3)
	var bev := clampi(int(radius * 0.16), 2, 5)
	_sb_hi = _flat(Color(0, 0, 0, 0), inner_r)
	_sb_hi.draw_center = false
	_sb_hi.border_color = Color(1, 1, 1, 0.62 * clampf(fill.a, 0.35, 1.0))
	_sb_hi.border_width_top = bev
	_sb_hi.border_blend = true
	_sb_lo = _flat(Color(0, 0, 0, 0), inner_r)
	_sb_lo.draw_center = false
	_sb_lo.border_color = Color(fill.lerp(Color(0.24, 0.16, 0.46), 0.62), 0.23)
	_sb_lo.border_width_bottom = bev + 2
	_sb_lo.border_blend = true
	if glow.a > 0.0:
		_sb_glow = _flat(glow, radius + 8)
	else:
		_sb_glow = null
	if ring_only:
		_sb_ring = _flat(Color(0, 0, 0, 0), radius + 5)
		_sb_ring.draw_center = false
		_sb_ring.border_color = border
		_sb_ring.set_border_width_all(4)
		_sb_glow = _flat(Color(border.r, border.g, border.b, 0.30), radius + 9)
	return self


func _flat(c: Color, r: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(r)
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.1
	return sb


func _draw(ci: RID, rect: Rect2) -> void:
	if _sb_body == null:
		build()
	if ring_only:
		_sb_glow.draw(ci, rect.grow(8.0))
		_sb_ring.draw(ci, rect.grow(5.0))
		return
	if _sb_glow:
		_sb_glow.draw(ci, rect.grow(7.0))
	var d := minf(depth, rect.size.y * 0.3)
	var body := Rect2(rect.position, Vector2(rect.size.x, rect.size.y - d))
	if pressed:
		body.position.y += d * 0.7
	var lip_r := Rect2(rect.position + Vector2(0, d), body.size) if d > 0.5 else body
	if _sb_soft:
		_sb_soft.draw(ci, lip_r)
	# The lip is the body's twin pushed down, so it shows as a darker band.
	_sb_lip.draw(ci, lip_r)
	if d > 3.0:
		_sb_lip_shine.draw(ci, lip_r.grow(-float(border_w)))
	_sb_body.draw(ci, body)
	var inner := body.grow(-float(border_w))
	var rr := maxf(float(radius - border_w), 2.0)
	if inner.size.x > 8.0 and inner.size.y > 8.0 and fill.a > 0.05:
		var k := clampf(fill.a, 0.3, 1.0)
		_shade(ci, inner, rr, Color(1, 1, 1, 0.14 * k), Color(1, 1, 1, 0.0), 0.0, 0.5)
		# Big pale pages keep their paper white: only a breath of the rim's colour.
		var big := smoothstep(150.0, 320.0, inner.size.y)
		var sh := fill.darkened(0.55).lerp(Color.from_hsv(border.h, maxf(border.s, 0.15), 0.80), maxf(big, 0.25 if fill.get_luminance() > 0.7 else 0.0))
		_shade(ci, inner, rr, Color(sh, 0.0), Color(sh, lerpf(0.20, 0.12, big) * k), lerpf(0.45, 0.30, big), 1.0)
	if dots.a > 0.0:
		_draw_dots(ci, body)
	if sheen > 0.0 and body.size.y > 16.0 and inner.size.x > 24.0:
		# Curved gloss: strong along the top, melting away towards the middle.
		var gh := minf(inner.size.y * 0.46, 20.0 + float(radius) * 0.8)
		var g := Rect2(inner.position + Vector2(3, 2), Vector2(inner.size.x - 6.0, gh))
		_shade(ci, g, maxf(rr - 2.0, 2.0), Color(1, 1, 1, minf(sheen * 1.10, 0.50)), Color(1, 1, 1, sheen * 0.15), 0.0, 1.0, maxf(rr * 0.45, 2.0))
	_sb_lo.draw(ci, inner)
	_sb_hi.draw(ci, inner)
	if sheen >= 0.3 and radius >= 14 and inner.size.y > 26.0 and inner.size.x > 64.0 and not pressed:
		_glint(ci, inner, rr)
	if stitch.a > 0.0:
		_draw_stitch(ci, body.grow(-stitch_inset), maxf(float(radius) - stitch_inset, 4.0))


static var _outline_cache: Dictionary = {}
## Gradient polygons already worked out (screens that move redraw every frame,
## nearly always with the same sizes and colours).
static var _gradients: Dictionary = {}
static var _stitches: Dictionary = {}
static var _dot_tex: ImageTexture


## A rounded rectangle's outline (relative to its corner), remembered by size.
static func _outline(sz: Vector2, r: float, r_bottom: float) -> PackedVector2Array:
	r = minf(r, minf(sz.x, sz.y) * 0.5)
	r_bottom = minf(r_bottom, minf(sz.x, sz.y) * 0.5)
	var key := Vector4(roundf(sz.x * 2.0), roundf(sz.y * 2.0), roundf(r), roundf(r_bottom))
	var pts: PackedVector2Array = _outline_cache.get(key, PackedVector2Array())
	if not pts.is_empty():
		return pts
	var corners := [[Vector2(r, r), PI, r], [Vector2(sz.x - r, r), PI * 1.5, r],
		[Vector2(sz.x - r_bottom, sz.y - r_bottom), 0.0, r_bottom], [Vector2(r_bottom, sz.y - r_bottom), PI * 0.5, r_bottom]]
	for c in corners:
		for k in 8:
			var a := float(c[1]) + PI * 0.5 * float(k) / 7.0
			pts.append((c[0] as Vector2) + Vector2(cos(a), sin(a)) * float(c[2]))
	if _outline_cache.size() > 240:
		_outline_cache.clear()
	_outline_cache[key] = pts
	return pts


## Fills a rounded rectangle with a vertical gradient: `top` at height u0
## (0..1) to `bottom` at u1. (The colour is linear between two heights, so one
## polygon draws it exactly.)
static func _shade(ci: RID, r: Rect2, rad: float, top: Color, bottom: Color, u0: float, u1: float, rad_b := -1.0) -> void:
	var g := _gradient(r.size, rad, top, bottom, u0, u1, rad_b)
	if (g[0] as PackedVector2Array).size() >= 3:
		RenderingServer.canvas_item_add_polygon(ci, Transform2D(0.0, r.position) * (g[0] as PackedVector2Array), g[1])


## [points from the corner, colours]
static func _gradient(sz: Vector2, rad: float, top: Color, bottom: Color, u0: float, u1: float, rad_b: float) -> Array:
	var key := hash([sz, rad, top, bottom, u0, u1, rad_b])
	if _gradients.has(key):
		return _gradients[key]
	var y0 := sz.y * u0
	var y1 := sz.y * u1
	var full := u0 <= 0.0 and u1 >= 1.0
	var base := _outline(sz, rad, rad if rad_b < 0.0 else rad_b)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var last := Vector2.INF
	for p in base:
		var q := p if full else Vector2(p.x, clampf(p.y, y0, y1))
		if q.distance_squared_to(last) < 0.04:
			continue
		last = q
		pts.append(q)
		cols.append(top.lerp(bottom, clampf((q.y - y0) / maxf(y1 - y0, 0.01), 0.0, 1.0)))
	if pts.size() > 2 and pts[0].distance_squared_to(pts[pts.size() - 1]) < 0.04:
		pts.remove_at(pts.size() - 1)
		cols.remove_at(cols.size() - 1)
	if _gradients.size() > 400:
		_gradients.clear()
	_gradients[key] = [pts, cols]
	return _gradients[key]


## The little wet highlight near the top-left corner of a sweet or a balloon.
func _glint(ci: RID, r: Rect2, rad: float) -> void:
	var a := 0.80 if fill.get_luminance() < 0.80 else 0.95
	var y := clampf(rad * 0.42, 6.0, 11.0)
	var x := clampf(rad * 0.78, 9.0, 26.0)
	var w := clampf(r.size.x * 0.05, 6.0, 16.0)
	var th := clampf(r.size.y * 0.06, 2.6, 5.0)
	var c := Color(1, 1, 1, a)
	RenderingServer.canvas_item_add_line(ci, r.position + Vector2(x, y), r.position + Vector2(x + w, y - 0.6), c, th, true)
	RenderingServer.canvas_item_add_circle(ci, r.position + Vector2(x, y), th * 0.5, c, true)
	RenderingServer.canvas_item_add_circle(ci, r.position + Vector2(x + w, y - 0.6), th * 0.5, c, true)
	RenderingServer.canvas_item_add_circle(ci, r.position + Vector2(x + w + th * 2.1, y - 0.6), th * 0.5, c, true)


## Polka dots: one small tile repeated, so a whole page costs one quad.
func _draw_dots(ci: RID, body: Rect2) -> void:
	if _dot_tex == null:
		var n := Vector2i(34, 58)
		var img := Image.create_empty(n.x, n.y, false, Image.FORMAT_RGBA8)
		for y in n.y:
			for x in n.x:
				var a := 0.0
				for c: Vector2 in [Vector2(17, 14.5), Vector2(0, 43.5), Vector2(34, 43.5)]:
					a = maxf(a, clampf(3.9 - (Vector2(x, y) + Vector2(0.5, 0.5)).distance_to(c), 0.0, 1.0))
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_dot_tex = ImageTexture.create_from_image(img)
	var pad := float(radius) * 0.7 + 2.0
	var r := body.grow(-pad)
	if r.size.x > 10.0 and r.size.y > 10.0:
		RenderingServer.canvas_item_add_texture_rect(ci, r, _dot_tex.get_rid(), true, dots)


## Dashed "felt stitching" around a rounded rectangle.
func _draw_stitch(ci: RID, r: Rect2, rad: float) -> void:
	if r.size.x < 20.0 or r.size.y < 20.0:
		return
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	var key := Vector3(r.size.x, r.size.y, rad)
	var lines: PackedVector2Array = _stitches.get(key, PackedVector2Array())
	if lines.is_empty():
		if _stitches.size() > 96:
			_stitches.clear()
		lines = _dashes(r.size, rad)
		_stitches[key] = lines
	RenderingServer.canvas_item_add_multiline(ci, Transform2D(0.0, r.position) * lines, PackedColorArray([stitch]), 2.0, true)


static func _dashes(sz: Vector2, rad: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var pts := PackedVector2Array()
	var corners := [[Vector2(sz.x - rad, rad), -PI * 0.5], [Vector2(sz.x - rad, sz.y - rad), 0.0],
		[Vector2(rad, sz.y - rad), PI * 0.5], [Vector2(rad, rad), PI]]
	pts.append(Vector2(rad, 0.0))
	for c in corners:
		var cc: Vector2 = c[0]
		var a0: float = c[1]
		for k in 7:
			var a := a0 + (PI * 0.5) * float(k) / 6.0
			pts.append(cc + Vector2(cos(a), sin(a)) * rad)
	pts.append(pts[0])
	var dash := 9.0
	var gap := 7.0
	var on := true
	var left := dash
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var seg := a.distance_to(b)
		var t := 0.0
		while t < seg - 0.01:
			var step := minf(left, seg - t)
			if on:
				out.append(a.lerp(b, t / seg))
				out.append(a.lerp(b, (t + step) / seg))
			t += step
			left -= step
			if left <= 0.01:
				on = not on
				left = dash if on else gap
	return out

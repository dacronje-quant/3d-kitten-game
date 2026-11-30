@tool
class_name StoryBox
extends StyleBox
## Chunky "storybook" panel / button skin used by every Whisker Isles menu.
##
## Instead of one flat rounded rectangle it stacks a few cheap layers so the
## panel reads like a squishy toy you could press:
##   soft drop shadow -> darker "lip" (the side of the button) -> body with a
##   crisp rim -> glossy top sheen -> faint inner highlight -> dashed felt
##   stitching -> optional polka-dot texture.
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


## Builds the inner layers. Call after changing any property.
func build() -> StoryBox:
	var lip_col := lip if lip.a > 0.0 else Color(fill.darkened(0.30), maxf(fill.a, 0.85))
	_sb_lip = _flat(lip_col, radius)
	_sb_lip.border_color = Color(border.darkened(0.25), border.a * 0.9)
	_sb_lip.set_border_width_all(border_w)
	if shadow > 0:
		_sb_lip.shadow_color = Color(0.10, 0.06, 0.20, 0.26)
		_sb_lip.shadow_size = shadow
		_sb_lip.shadow_offset = Vector2(0, 4)
	_sb_body = _flat(fill, radius)
	_sb_body.border_color = border
	_sb_body.set_border_width_all(border_w)
	var inset := border_w + 2
	_sb_sheen = _flat(Color(1, 1, 1, sheen), maxi(radius - inset, 3))
	_sb_sheen.corner_radius_bottom_left = maxi(int(radius * 0.5), 3)
	_sb_sheen.corner_radius_bottom_right = maxi(int(radius * 0.5), 3)
	_sb_rim = _flat(Color(0, 0, 0, 0), maxi(radius - border_w - 1, 3))
	_sb_rim.draw_center = false
	_sb_rim.border_color = Color(1, 1, 1, 0.30)
	_sb_rim.set_border_width_all(2)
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
	# The lip is the body's twin pushed down, so it shows as a darker band.
	if d > 0.5:
		_sb_lip.draw(ci, Rect2(rect.position + Vector2(0, d), body.size))
	else:
		_sb_lip.draw(ci, body)
	_sb_body.draw(ci, body)
	if dots.a > 0.0:
		_draw_dots(ci, body)
	var inset := float(border_w) + 2.0
	if sheen > 0.0 and body.size.y > 16.0:
		var sh := Rect2(body.position + Vector2(inset, inset), Vector2(body.size.x - inset * 2.0, minf(body.size.y * 0.44, 22.0 + float(radius) * 0.9)))
		_sb_sheen.draw(ci, sh)
	_sb_rim.draw(ci, body.grow(-float(border_w) - 1.0))
	if stitch.a > 0.0:
		_draw_stitch(ci, body.grow(-stitch_inset), maxf(float(radius) - stitch_inset, 4.0))


func _draw_dots(ci: RID, body: Rect2) -> void:
	var step := 34.0
	var pad := float(radius) * 0.7 + 6.0
	var y := body.position.y + pad
	var row := 0
	while y < body.end.y - pad:
		var x := body.position.x + pad + (step * 0.5 if row % 2 == 1 else 0.0)
		while x < body.end.x - pad:
			RenderingServer.canvas_item_add_circle(ci, Vector2(x, y), 3.4, dots, true)
			x += step
		y += step * 0.86
		row += 1


## Dashed "felt stitching" around a rounded rectangle.
func _draw_stitch(ci: RID, r: Rect2, rad: float) -> void:
	if r.size.x < 20.0 or r.size.y < 20.0:
		return
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	var pts := PackedVector2Array()
	var corners := [
		[Vector2(r.end.x - rad, r.position.y + rad), -PI * 0.5],
		[Vector2(r.end.x - rad, r.end.y - rad), 0.0],
		[Vector2(r.position.x + rad, r.end.y - rad), PI * 0.5],
		[Vector2(r.position.x + rad, r.position.y + rad), PI],
	]
	pts.append(Vector2(r.position.x + rad, r.position.y))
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
				RenderingServer.canvas_item_add_line(ci, a.lerp(b, t / seg), a.lerp(b, (t + step) / seg), stitch, 2.0, true)
			t += step
			left -= step
			if left <= 0.01:
				on = not on
				left = dash if on else gap

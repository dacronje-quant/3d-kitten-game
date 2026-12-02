extends SceneTree
## Bakes the WhiskerGlyphs strokes into the game's fonts (run again after editing
## a letter):
##   godot --headless --path . --script res://tools/make_font.gd
##
## Each font is a distance-field FontFile, so it stays crisp at any size and can
## be outlined like any other font:
##   whisker_bold      titles, buttons, numbers
##   whisker_regular   small print (a lighter stroke)
##   whisker_gloss     only the highlight along the top of each bold stroke
##   whisker_shade     only the shadow along the bottom of each bold stroke
## The last two share the bold font's spacing: UiTheme.draw_puffy() stacks them
## on top of it to make the jelly-sweet lettering.

const OUT := "res://world/ui/fonts/"
## Pixels per em in the distance field, and how far it reaches round each stroke.
const EM := 48
const RANGE := 20.0
## A capital (stroke included) is 0.72 em tall, like the font it replaces, so the
## hand-placed baselines all over the menus still line up.
const CAP_EM := 0.72
const ATLAS := Vector2i(1024, 1024)


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var t0 := Time.get_ticks_msec()
	_bake("whisker_bold", WhiskerGlyphs.BOLD, "", 1.0)
	_bake("whisker_regular", 1.42, "", 0.97)
	_bake("whisker_gloss", WhiskerGlyphs.BOLD, "gloss", 1.0)
	_bake("whisker_shade", WhiskerGlyphs.BOLD, "shade", 1.0)
	print("fonts baked in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	quit()


func _bake(file: String, thick: float, layer: String, squeeze: float) -> void:
	var unit := CAP_EM * EM / (WhiskerGlyphs.CAP + WhiskerGlyphs.BOLD)
	var pad := RANGE * 0.5 + 1.0
	var font := FontFile.new()
	font.font_name = file
	font.allow_system_fallback = true
	font.multichannel_signed_distance_field = true
	font.msdf_pixel_range = int(RANGE)
	font.msdf_size = EM
	font.generate_mipmaps = false
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	font.hinting = TextServer.HINTING_NONE
	font.force_autohinter = false
	font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	var size := Vector2i(EM, 0)
	font.set_cache_ascent(0, EM, (WhiskerGlyphs.ASC + thick * 0.5 + 0.9) * unit)
	font.set_cache_descent(0, EM, (-WhiskerGlyphs.DESC + thick * 0.5 + 0.5) * unit)
	font.set_cache_underline_position(0, EM, 2.0 * unit)
	font.set_cache_underline_thickness(0, EM, 1.0 * unit)
	font.set_cache_scale(0, EM, 1.0)

	var img := Image.create_empty(ATLAS.x, ATLAS.y, false, Image.FORMAT_RGBA8)
	var pen := Vector2i(1, 1)
	var row_h := 0
	var set_chars := WhiskerGlyphs.charset()
	for i in set_chars.length():
		var ch := set_chars[i]
		var code := ch.unicode_at(0)
		var g := WhiskerGlyphs.glyph(ch)
		var adv := WhiskerGlyphs.advance(ch, WhiskerGlyphs.BOLD if thick > 1.6 else thick + 0.25) * unit * squeeze
		font.set_glyph_advance(0, EM, code, Vector2(adv, 0))
		var segs := _segments(g, unit, squeeze)
		if segs.is_empty():
			font.set_glyph_offset(0, size, code, Vector2.ZERO)
			font.set_glyph_size(0, size, code, Vector2.ZERO)
			font.set_glyph_uv_rect(0, size, code, Rect2())
			font.set_glyph_texture_idx(0, size, code, 0)
			continue
		var lo := Vector2.INF
		var hi := -Vector2.INF
		for s in segs:
			lo = lo.min(s[0]).min(s[1])
			hi = hi.max(s[0]).max(s[1])
		var rad := thick * 0.5 * unit
		lo -= Vector2.ONE * (rad + pad)
		hi += Vector2.ONE * (rad + pad)
		lo = lo.floor()
		hi = hi.ceil()
		var w := int(hi.x - lo.x)
		var h := int(hi.y - lo.y)
		if pen.x + w + 1 > ATLAS.x:
			pen = Vector2i(1, pen.y + row_h + 1)
			row_h = 0
		row_h = maxi(row_h, h)
		if pen.y + h > ATLAS.y:
			push_error("atlas full at %s" % ch)
			return
		for y in h:
			for x in w:
				var p := lo + Vector2(x + 0.5, y + 0.5)
				var d := _dist(p, segs) - rad
				if layer == "gloss":
					# Inside the stroke, but not inside the same stroke moved down.
					var inner := d + rad * 0.34
					var low := _dist(p - Vector2(rad * 0.10, rad * 0.62), segs) - rad * 0.74
					d = maxf(inner, -low)
				elif layer == "shade":
					var up := _dist(p + Vector2(0.0, rad * 0.50), segs) - rad * 0.92
					d = maxf(d + 0.2, -up)
				var v := clampf(0.5 - d / RANGE, 0.0, 1.0)
				img.set_pixel(pen.x + x, pen.y + y, Color(v, v, v, v))
		# Glyph quads are placed from the pen on the baseline, y down.
		var bearing := (thick * 0.5 + 0.42) * unit * squeeze
		font.set_glyph_offset(0, size, code, Vector2(lo.x + bearing, lo.y))
		font.set_glyph_size(0, size, code, Vector2(w, h))
		font.set_glyph_uv_rect(0, size, code, Rect2(pen.x, pen.y, w, h))
		font.set_glyph_texture_idx(0, size, code, 0)
		pen.x += w + 1
	var used := mini(ATLAS.y, nearest_po2(pen.y + row_h + 1))
	if used < ATLAS.y:
		img = img.get_region(Rect2i(0, 0, ATLAS.x, used))
	font.set_texture_image(0, size, 0, img)
	for a in set_chars.length():
		for b in set_chars.length():
			var k := WhiskerGlyphs.kern(set_chars[a], set_chars[b])
			if k != 0.0:
				font.set_kerning(0, EM, Vector2i(set_chars.unicode_at(a), set_chars.unicode_at(b)), Vector2(k * unit * squeeze, 0))
	var err := ResourceSaver.save(font, OUT + file + ".res", ResourceSaver.FLAG_COMPRESS)
	print("%s: %d glyphs, %dx%d, %s" % [file, set_chars.length(), img.get_width(), img.get_height(), error_string(err)])


## The glyph's strokes as line segments in pixels, y down.
func _segments(g: Array, unit: float, squeeze: float) -> Array:
	var out: Array = []
	if g.is_empty():
		return out
	for st: PackedVector2Array in g[1]:
		for i in st.size():
			var a := Vector2(st[i].x * squeeze, -st[i].y) * unit - Vector2(0, WhiskerGlyphs.BOLD * 0.5 * unit)
			var nxt := st[mini(i + 1, st.size() - 1)]
			var b := Vector2(nxt.x * squeeze, -nxt.y) * unit - Vector2(0, WhiskerGlyphs.BOLD * 0.5 * unit)
			if i < st.size() - 1 or st.size() == 1:
				out.append([a, b])
	return out


func _dist(p: Vector2, segs: Array) -> float:
	var best := INF
	for s in segs:
		var a: Vector2 = s[0]
		var ab: Vector2 = s[1] - a
		var l2 := ab.length_squared()
		var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0) if l2 > 0.0001 else 0.0
		var d := p.distance_squared_to(a + ab * t)
		if d < best:
			best = d
	return sqrt(best)

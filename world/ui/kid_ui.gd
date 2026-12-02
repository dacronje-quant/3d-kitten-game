class_name KidUi
extends RefCounted
## Shared 5-Year-Old Friendly ("Zero-Reading") Storybook UI primitives.
## Provides universal icon-first buttons (round coral X, glossy GO!/AGAIN/HOME
## pills), tactile icon+number counters, biome lock tiles, visual stamp slots,
## and crisp vector pictograms reused across every menu in Whisker Isles.

const BIOME_TINTS := {
	"home_meadow": Color(0.56, 0.88, 0.46),
	"beach_bay": Color(0.32, 0.82, 0.96),
	"mushroom_forest": Color(0.72, 0.56, 0.96),
	"candy_clouds": Color(1.0, 0.62, 0.82),
	"snowy_peaks": Color(0.52, 0.80, 1.0),
	"wizards_tower": Color(0.56, 0.52, 0.96),
	"fairy_ballet": Color(1.0, 0.68, 0.88),
	"jungle_forest": Color(0.36, 0.80, 0.48),
	"sky_castle": Color(1.0, 0.82, 0.34),
}


## Universal round coral close X button (replaces text "Done" / "Leave" buttons).
static func make_close_x(cb: Callable, diameter := 56.0) -> Button:
	var b := Button.new()
	b.text = ""
	b.custom_minimum_size = Vector2(diameter, diameter)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var r := int(diameter * 0.5)
	UiTheme.style_button(b, UiTheme.CORAL, {"radius": r, "depth": 5.0, "margin": 0.0, "shadow": 7})
	var gx := _GlyphCtrl.new()
	gx.kind = "close"
	gx.glyph_color = Color.WHITE
	gx.icon_scale = 0.44
	gx.set_anchors_preset(Control.PRESET_FULL_RECT)
	gx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(gx)
	b.pressed.connect(cb)
	return b


## Soft tinted backdrop dim behind full-screen menus (keeps zero conflicts with UiTheme).
static func backdrop(glow := Color(0.56, 0.62, 1.0), strength := 0.72) -> ColorRect:
	var r := ColorRect.new()
	r.name = "Backdrop"
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.color = Color(glow.r * 0.14 + 0.06, glow.g * 0.10 + 0.04, glow.b * 0.18 + 0.14, 0.56 * strength)
	return r


## Chunky outlined sticker/puffy text helper (self-contained in KidUi).
static func draw_puffy(canvas: CanvasItem, pos: Vector2, text: String, align: HorizontalAlignment,
		w: float, fs: int, face := Color.WHITE, edge := Color(0.24, 0.14, 0.40), opts := {}) -> void:
	if text == "":
		return
	var fb := UiTheme.font_bold()
	var ol := int(opts.get("outline", clampi(roundi(fs * 0.22), 4, 12)))
	var depth := float(opts.get("depth", 2.0))
	canvas.draw_string_outline(fb, pos + Vector2(0, depth), text, align, w, fs, ol, Color(edge.r, edge.g, edge.b, 0.75 * face.a))
	canvas.draw_string_outline(fb, pos, text, align, w, fs, ol, Color(edge.r, edge.g, edge.b, 0.92 * face.a))
	canvas.draw_string(fb, pos, text, align, w, fs, face)


## Universal squishy icon-first action pill (GO!, AGAIN, HOME, NEXT, etc.).
static func make_icon_pill(icon_kind: String, short_text: String, fill: Color, cb: Callable,
		min_sz := Vector2(190, 62), font_sz := 24, glint := false) -> Button:
	var b := Button.new()
	b.text = ""
	b.custom_minimum_size = min_sz
	var rad := int(minf(min_sz.y * 0.48, 30.0))
	UiTheme.style_button(b, fill, {"radius": rad, "depth": 6.0, "font_size": font_sz, "stitch": glint})
	var row := _IconPillContent.new()
	row.icon_kind = icon_kind
	row.short_text = short_text
	row.fill = fill
	row.font_sz = font_sz
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	b.pressed.connect(cb)
	return b


## Glossy coral close X circle for _draw()-based overlays (Map, Settings, Wardrobe).
static func draw_close_x_circle(canvas: CanvasItem, c: Vector2, r := 24.0) -> void:
	UiTheme.draw_gloss_circle(canvas, c, r, UiTheme.CORAL, Color.WHITE, false, 0.0, 4.0)
	var d := r * 0.40
	var lw := maxf(3.0, r * 0.18)
	canvas.draw_line(c + Vector2(-d, -d), c + Vector2(d, d), Color.WHITE, lw, true)
	canvas.draw_line(c + Vector2(d, -d), c + Vector2(-d, d), Color.WHITE, lw, true)


## Friendly round white lock pin with golden padlock.
static func draw_lock_pin(canvas: CanvasItem, c: Vector2, r := 15.0) -> void:
	canvas.draw_circle(c + Vector2(0, 2.0), r + 1.0, Color(0.14, 0.09, 0.28, 0.24))
	canvas.draw_circle(c, r, Color.WHITE)
	canvas.draw_arc(c, r, 0.0, TAU, 20, Color(0.84, 0.78, 0.92), 2.0, true)
	draw_icon(canvas, "lock", c, r * 0.68, Color(0.95, 0.68, 0.14))


## Tactile Storybook counter pill (icon on left + crisp number on right).
static func draw_counter_pill(canvas: CanvasItem, rect: Rect2, icon_kind: String, value_txt: String,
		fill: Color, rim: Color, font_sz := 21, icon_col := Color.WHITE) -> void:
	var rad := int(minf(rect.size.y * 0.48, 24.0))
	UiTheme.draw_story_rect(canvas, rect, fill, rim, rad, 5.0, {"border_w": 2, "shadow": 6})
	var cy := rect.position.y + (rect.size.y - 5.0) * 0.5
	var ic_r := clampf(rect.size.y * 0.28, 10.0, 18.0)
	draw_icon(canvas, icon_kind, Vector2(rect.position.x + ic_r + 14.0, cy), ic_r, icon_col)
	var tx := rect.position.x + ic_r * 2.0 + 20.0
	var tw := maxf(24.0, rect.end.x - tx - 10.0)
	var dark_bg := fill.get_luminance() < 0.62
	if dark_bg:
		KidUi.draw_puffy(canvas, Vector2(tx, cy + float(font_sz) * 0.35), value_txt, HORIZONTAL_ALIGNMENT_CENTER, tw, font_sz, Color.WHITE, fill.darkened(0.55), {"depth": 2.0, "outline": 4, "shadow": 0.18})
	else:
		canvas.draw_string(UiTheme.font_bold(), Vector2(tx, cy + float(font_sz) * 0.35), value_txt, HORIZONTAL_ALIGNMENT_CENTER, tw, font_sz, UiTheme.INK)


## Soft pastel biome-colored locked tile with biome landmark icon + lock pin.
static func draw_biome_locked_tile(canvas: CanvasItem, rect: Rect2, island_id: String) -> void:
	var tint: Color = BIOME_TINTS.get(island_id, Color(0.76, 0.72, 0.88))
	var fill := tint.lerp(Color.WHITE, 0.68)
	var rim := tint.lerp(Color.WHITE, 0.22)
	UiTheme.draw_story_rect(canvas, rect, fill, rim, 20, 5.0, {"border_w": 3, "shadow": 4, "sheen": 0.20})
	var c := Vector2(rect.get_center().x, rect.position.y + (rect.size.y - 5.0) * 0.5)
	var ir := clampf(minf(rect.size.x, rect.size.y) * 0.26, 14.0, 28.0)
	draw_icon(canvas, island_id, c, ir, tint.darkened(0.20))
	draw_lock_pin(canvas, Vector2(rect.end.x - 19.0, rect.end.y - 23.0), 13.0)


## Circular icon-only race format badge (0 = Run flag, 1 = Points rings, 2 = Survival crown).
static func draw_format_badge(canvas: CanvasItem, c: Vector2, r: float, fmt: int) -> void:
	var col := UiTheme.MINT
	var kind := "flag"
	if fmt == 1:
		col = UiTheme.AQUA
		kind = "target"
	elif fmt == 2:
		col = UiTheme.LAVENDER
		kind = "crown"
	UiTheme.draw_gloss_circle(canvas, c, r, col, Color.WHITE, false, 0.0, 3.0)
	draw_icon(canvas, kind, c, r * 0.56, Color.WHITE)


## Visual unlock stamp tracker: lock icon + `need` stamp circles + "have / need".
static func draw_stamp_slots(canvas: CanvasItem, rect: Rect2, have: int, need: int, icon_kind := "island") -> void:
	var cy := rect.position.y + (rect.size.y - 4.0) * 0.5
	var slot_r := clampf(rect.size.y * 0.31, 14.0, 22.0)
	var gap := slot_r * 2.55
	var total_w := 36.0 + float(need) * gap + 64.0
	var x0 := rect.get_center().x - total_w * 0.5 + 16.0
	draw_icon(canvas, "lock", Vector2(x0, cy), slot_r * 0.72, Color(0.56, 0.48, 0.70))
	var sx := x0 + 38.0
	for i in need:
		var sc := Vector2(sx + float(i) * gap, cy)
		if i < have:
			UiTheme.draw_gloss_circle(canvas, sc, slot_r, UiTheme.MINT, Color.WHITE, false, 0.0, 2.0)
			draw_icon(canvas, "check", sc, slot_r * 0.54, Color.WHITE)
		else:
			canvas.draw_circle(sc, slot_r, Color(1, 1, 1, 0.85))
			canvas.draw_arc(sc, slot_r, 0.0, TAU, 24, Color(0.68, 0.62, 0.80), 2.5, true)
			draw_icon(canvas, icon_kind, sc, slot_r * 0.54, Color(0.64, 0.58, 0.76, 0.65))
	var tx := sx + float(need - 1) * gap + slot_r + 14.0
	canvas.draw_string(UiTheme.font_bold(), Vector2(tx, cy + 8.0), "%d / %d" % [mini(have, need), need],
		HORIZONTAL_ALIGNMENT_LEFT, 74.0, 22, Color(0.42, 0.34, 0.58))


## Universal crisp vector icon library for every menu in Whisker Isles.
static func draw_icon(canvas: CanvasItem, kind: String, c: Vector2, r: float, col := Color.WHITE) -> void:
	match kind:
		"play":
			var pts := PackedVector2Array([
				c + Vector2(-r * 0.58, -r * 0.74),
				c + Vector2(r * 0.84, 0.0),
				c + Vector2(-r * 0.58, r * 0.74),
			])
			canvas.draw_colored_polygon(pts, col)
		"again":
			var lw := maxf(2.6, r * 0.24)
			canvas.draw_arc(c, r * 0.66, -0.35, TAU - 1.1, 20, col, lw, true)
			var tip := c + Vector2(r * 0.74, -r * 0.34)
			canvas.draw_colored_polygon(PackedVector2Array([
				tip + Vector2(r * 0.20, r * 0.34),
				tip + Vector2(-r * 0.44, r * 0.22),
				tip + Vector2(r * 0.06, -r * 0.36),
			]), col)
		"home":
			canvas.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-r * 0.88, -r * 0.02),
				c + Vector2(0.0, -r * 0.86),
				c + Vector2(r * 0.88, -r * 0.02),
			]), col)
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.60, -r * 0.04), Vector2(r * 1.20, r * 0.82)), col)
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.20, r * 0.26), Vector2(r * 0.40, r * 0.52)), Color(0.24, 0.16, 0.34, 0.35))
		"close":
			var d := r * 0.72
			var lw := maxf(3.0, r * 0.32)
			canvas.draw_line(c + Vector2(-d, -d), c + Vector2(d, d), col, lw, true)
			canvas.draw_line(c + Vector2(d, -d), c + Vector2(-d, d), col, lw, true)
		"lock":
			var lw := maxf(2.4, r * 0.22)
			canvas.draw_arc(c + Vector2(0, -r * 0.24), r * 0.42, PI, TAU, 14, col.darkened(0.18), lw, true)
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.62, -r * 0.16), Vector2(r * 1.24, r * 0.94)), col)
			canvas.draw_circle(c + Vector2(0, r * 0.28), r * 0.16, Color(0.24, 0.16, 0.30, 0.55))
		"check":
			var lw := maxf(3.0, r * 0.28)
			canvas.draw_polyline(PackedVector2Array([
				c + Vector2(-r * 0.62, r * 0.05),
				c + Vector2(-r * 0.14, r * 0.55),
				c + Vector2(r * 0.68, -r * 0.48),
			]), col, lw, true)
		"star":
			var pts := PackedVector2Array()
			for i in 10:
				var a := TAU * float(i) / 10.0 - PI * 0.5
				pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.44))
			canvas.draw_colored_polygon(pts, col)
		"heart":
			canvas.draw_circle(c + Vector2(-r * 0.36, -r * 0.16), r * 0.44, col)
			canvas.draw_circle(c + Vector2(r * 0.36, -r * 0.16), r * 0.44, col)
			canvas.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-r * 0.78, -r * 0.04),
				c + Vector2(r * 0.78, -r * 0.04),
				c + Vector2(0.0, r * 0.86),
			]), col)
		"fish":
			var body := PackedVector2Array()
			for i in 16:
				var a := TAU * float(i) / 16.0
				body.append(c + Vector2(cos(a) * r * 0.72 + r * 0.14, sin(a) * r * 0.48))
			canvas.draw_colored_polygon(body, col)
			canvas.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-r * 0.44, 0.0),
				c + Vector2(-r * 0.96, -r * 0.48),
				c + Vector2(-r * 0.96, r * 0.48),
			]), col.darkened(0.18))
			canvas.draw_circle(c + Vector2(r * 0.42, -r * 0.12), maxf(1.8, r * 0.12), Color(0.18, 0.12, 0.24))
		"yarn":
			canvas.draw_circle(c, r * 0.76, col)
			canvas.draw_arc(c, r * 0.76, 0.0, TAU, 20, col.darkened(0.28), maxf(1.8, r * 0.12), true)
			canvas.draw_arc(c + Vector2(-r * 0.22, -r * 0.10), r * 0.56, -0.5, 1.4, 10, col.lightened(0.32), maxf(1.8, r * 0.12), true)
			canvas.draw_arc(c + Vector2(r * 0.22, r * 0.16), r * 0.52, PI - 0.5, PI + 1.4, 10, col.darkened(0.24), maxf(1.8, r * 0.12), true)
		"gift":
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.68, -r * 0.24), Vector2(r * 1.36, r * 0.98)), col)
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.76, -r * 0.46), Vector2(r * 1.52, r * 0.30)), col.lightened(0.14))
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.14, -r * 0.46), Vector2(r * 0.28, r * 1.20)), Color(1.0, 0.92, 0.52))
			canvas.draw_arc(c + Vector2(-r * 0.26, -r * 0.62), r * 0.22, 0.0, TAU, 12, Color(1.0, 0.92, 0.52), maxf(2.0, r * 0.14), true)
			canvas.draw_arc(c + Vector2(r * 0.26, -r * 0.62), r * 0.22, 0.0, TAU, 12, Color(1.0, 0.92, 0.52), maxf(2.0, r * 0.14), true)
		"trophy":
			var s := r / 26.0
			RaceUiArt.draw_trophy(canvas, c, s, col)
		"crown":
			var pts := PackedVector2Array([
				c + Vector2(-r * 0.74, r * 0.46), c + Vector2(-r * 0.84, -r * 0.38),
				c + Vector2(-r * 0.34, 0.0), c + Vector2(0.0, -r * 0.64),
				c + Vector2(r * 0.34, 0.0), c + Vector2(r * 0.84, -r * 0.38),
				c + Vector2(r * 0.74, r * 0.46),
			])
			canvas.draw_colored_polygon(pts, col)
		"flag":
			canvas.draw_line(c + Vector2(-r * 0.56, -r * 0.76), c + Vector2(-r * 0.56, r * 0.78), col, maxf(2.4, r * 0.18), true)
			var cs := r * 0.38
			for kx in 3:
				for ky in 2:
					var fcol := col if (kx + ky) % 2 == 0 else Color(0.16, 0.12, 0.28, 0.85)
					canvas.draw_rect(Rect2(c + Vector2(-r * 0.42 + kx * cs, -r * 0.72 + ky * cs), Vector2(cs, cs)), fcol)
		"target":
			var lw := maxf(2.4, r * 0.18)
			canvas.draw_arc(c, r * 0.78, 0.0, TAU, 22, col, lw, true)
			canvas.draw_arc(c, r * 0.44, 0.0, TAU, 18, col, lw, true)
			canvas.draw_circle(c, r * 0.18, col)
		"map", "island":
			canvas.draw_circle(c + Vector2(0, r * 0.28), r * 0.58, Color(0.32, 0.80, 0.96, 0.55) if col == Color.WHITE else col.lightened(0.28))
			var hill := PackedVector2Array([
				c + Vector2(-r * 0.72, r * 0.46), c + Vector2(-r * 0.30, -r * 0.12),
				c + Vector2(r * 0.30, -r * 0.12), c + Vector2(r * 0.72, r * 0.46),
			])
			canvas.draw_colored_polygon(hill, col)
			canvas.draw_line(c + Vector2(0, -r * 0.08), c + Vector2(r * 0.08, -r * 0.62), col.darkened(0.15), maxf(2.2, r * 0.16), true)
			canvas.draw_circle(c + Vector2(-r * 0.18, -r * 0.60), r * 0.24, col)
			canvas.draw_circle(c + Vector2(r * 0.24, -r * 0.58), r * 0.24, col)
		"gear":
			canvas.draw_arc(c, r * 0.50, 0.0, TAU, 18, col, maxf(3.0, r * 0.24), true)
			for i in 8:
				var a := TAU * float(i) / 8.0
				var d := Vector2(cos(a), sin(a))
				canvas.draw_line(c + d * r * 0.56, c + d * r * 0.86, col, maxf(2.6, r * 0.22), true)
		"easy", "paw":
			canvas.draw_circle(c + Vector2(0, r * 0.22), r * 0.44, col)
			for k in 4:
				var a := lerpf(-2.4, -0.74, float(k) / 3.0)
				canvas.draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.72 + Vector2(0, r * 0.12), r * 0.20, col)
		"music":
			canvas.draw_circle(c + Vector2(-r * 0.34, r * 0.44), r * 0.28, col)
			canvas.draw_circle(c + Vector2(r * 0.34, r * 0.28), r * 0.28, col)
			canvas.draw_line(c + Vector2(-r * 0.08, r * 0.42), c + Vector2(-r * 0.08, -r * 0.62), col, maxf(2.6, r * 0.18), true)
			canvas.draw_line(c + Vector2(r * 0.60, r * 0.26), c + Vector2(r * 0.60, -r * 0.78), col, maxf(2.6, r * 0.18), true)
			canvas.draw_line(c + Vector2(-r * 0.08, -r * 0.62), c + Vector2(r * 0.60, -r * 0.78), col, maxf(3.6, r * 0.24), true)
		"sfx":
			canvas.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-r * 0.72, -r * 0.28), c + Vector2(-r * 0.26, -r * 0.28),
				c + Vector2(r * 0.18, -r * 0.72), c + Vector2(r * 0.18, r * 0.72),
				c + Vector2(-r * 0.26, r * 0.28), c + Vector2(-r * 0.72, r * 0.28),
			]), col)
			canvas.draw_arc(c + Vector2(r * 0.22, 0.0), r * 0.42, -0.85, 0.85, 8, col, maxf(2.2, r * 0.16), true)
			canvas.draw_arc(c + Vector2(r * 0.22, 0.0), r * 0.70, -0.85, 0.85, 10, col, maxf(2.0, r * 0.14), true)
		"haptics":
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.34, -r * 0.62), Vector2(r * 0.68, r * 1.24)), col, false, maxf(2.4, r * 0.16))
			canvas.draw_arc(c + Vector2(-r * 0.62, 0.0), r * 0.34, PI * 0.65, PI * 1.35, 6, col, maxf(2.2, r * 0.14), true)
			canvas.draw_arc(c + Vector2(r * 0.62, 0.0), r * 0.34, -PI * 0.35, PI * 0.35, 6, col, maxf(2.2, r * 0.14), true)
		"fps", "bolt":
			canvas.draw_colored_polygon(PackedVector2Array([
				c + Vector2(r * 0.18, -r * 0.86), c + Vector2(-r * 0.54, r * 0.06),
				c + Vector2(0.0, r * 0.06), c + Vector2(-r * 0.18, r * 0.86),
				c + Vector2(r * 0.56, -r * 0.10), c + Vector2(r * 0.04, -r * 0.10),
			]), col)
		"camera":
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.74, -r * 0.42), Vector2(r * 1.48, r * 0.96)), col)
			canvas.draw_circle(c + Vector2(0, r * 0.06), r * 0.32, Color(0.24, 0.18, 0.40, 0.75))
			canvas.draw_circle(c + Vector2(0, r * 0.06), r * 0.16, Color.WHITE)
		"hands":
			var lw := maxf(2.4, r * 0.18)
			canvas.draw_line(c + Vector2(-r * 0.76, 0), c + Vector2(r * 0.76, 0), col, lw, true)
			canvas.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.38, -r * 0.38), c + Vector2(-r * 0.76, 0), c + Vector2(-r * 0.38, r * 0.38)]), col, lw, true)
			canvas.draw_polyline(PackedVector2Array([c + Vector2(r * 0.38, -r * 0.38), c + Vector2(r * 0.76, 0), c + Vector2(r * 0.38, r * 0.38)]), col, lw, true)
		"turtle":
			canvas.draw_arc(c + Vector2(-r * 0.08, r * 0.24), r * 0.56, PI, TAU, 14, col, maxf(3.0, r * 0.34), true)
			canvas.draw_circle(c + Vector2(r * 0.58, r * 0.12), r * 0.24, col)
			canvas.draw_line(c + Vector2(-r * 0.64, r * 0.32), c + Vector2(r * 0.54, r * 0.32), col, maxf(2.6, r * 0.18), true)
		"cat":
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.62, -r * 0.18), c + Vector2(-r * 0.52, -r * 0.82), c + Vector2(-r * 0.08, -r * 0.44)]), col)
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.62, -r * 0.18), c + Vector2(r * 0.52, -r * 0.82), c + Vector2(r * 0.08, -r * 0.44)]), col)
			canvas.draw_circle(c + Vector2(0, r * 0.08), r * 0.64, col)
			canvas.draw_circle(c + Vector2(-r * 0.24, r * 0.02), maxf(1.8, r * 0.11), Color(0.20, 0.14, 0.30))
			canvas.draw_circle(c + Vector2(r * 0.24, r * 0.02), maxf(1.8, r * 0.11), Color(0.20, 0.14, 0.30))
		"pencil":
			var lw := maxf(3.0, r * 0.32)
			canvas.draw_line(c + Vector2(-r * 0.46, r * 0.46), c + Vector2(r * 0.52, -r * 0.52), col, lw, true)
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.72, r * 0.72), c + Vector2(-r * 0.58, r * 0.26), c + Vector2(-r * 0.26, r * 0.58)]), col)
		"eye":
			var lw := maxf(2.2, r * 0.16)
			canvas.draw_arc(c + Vector2(0, r * 0.24), r * 0.72, PI * 1.15, PI * 1.85, 14, col, lw, true)
			canvas.draw_arc(c + Vector2(0, -r * 0.24), r * 0.72, PI * 0.15, PI * 0.85, 14, col, lw, true)
			canvas.draw_circle(c, r * 0.28, col)
		# Biome landmark pictograms!
		"home_meadow":
			for i in 6:
				var a := TAU * float(i) / 6.0
				canvas.draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.48, r * 0.30, Color.WHITE)
			canvas.draw_circle(c, r * 0.34, RaceUiArt.GOLD_MID)
		"beach_bay":
			canvas.draw_line(c + Vector2(-r * 0.12, r * 0.72), c + Vector2(r * 0.06, -r * 0.30), Color(0.68, 0.46, 0.24), maxf(3.0, r * 0.22), true)
			for ang: float in [-2.6, -1.8, -0.9, -0.2]:
				canvas.draw_line(c + Vector2(r * 0.06, -r * 0.30), c + Vector2(r * 0.06 + cos(ang) * r * 0.74, -r * 0.30 + sin(ang) * r * 0.52), col, maxf(3.2, r * 0.24), true)
			canvas.draw_arc(c + Vector2(0, r * 0.74), r * 0.70, PI * 1.15, PI * 1.85, 12, Color(0.18, 0.72, 0.94), maxf(2.4, r * 0.16), true)
		"mushroom_forest":
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.26, 0.0), Vector2(r * 0.52, r * 0.76)), Color(0.98, 0.94, 0.88))
			var cap := PackedVector2Array()
			for k in 13:
				var a := PI + PI * float(k) / 12.0
				cap.append(c + Vector2(cos(a) * r * 0.84, sin(a) * r * 0.76 + r * 0.08))
			canvas.draw_colored_polygon(cap, col)
			canvas.draw_circle(c + Vector2(-r * 0.32, -r * 0.24), r * 0.16, Color.WHITE)
			canvas.draw_circle(c + Vector2(r * 0.26, -r * 0.30), r * 0.13, Color.WHITE)
		"candy_clouds":
			canvas.draw_line(c + Vector2(0, r * 0.16), c + Vector2(0, r * 0.84), Color.WHITE, maxf(2.8, r * 0.18), true)
			canvas.draw_circle(c + Vector2(0, -r * 0.18), r * 0.62, col)
			canvas.draw_arc(c + Vector2(0, -r * 0.18), r * 0.36, 0.0, TAU * 0.85, 16, Color.WHITE, maxf(2.4, r * 0.16), true)
		"snowy_peaks":
			var lw := maxf(2.4, r * 0.16)
			for i in 3:
				var a := PI * float(i) / 3.0
				var d := Vector2(cos(a), sin(a)) * r * 0.76
				canvas.draw_line(c - d, c + d, col, lw, true)
			canvas.draw_circle(c, r * 0.18, Color.WHITE)
		"wizards_tower":
			canvas.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-r * 0.68, r * 0.44), c + Vector2(r * 0.08, -r * 0.82), c + Vector2(r * 0.68, r * 0.44),
			]), col)
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.88, r * 0.36), Vector2(r * 1.76, r * 0.24)), col.darkened(0.15))
			draw_icon(canvas, "star", c + Vector2(0, r * 0.04), r * 0.24, RaceUiArt.GOLD_LIGHT)
		"fairy_ballet":
			canvas.draw_colored_polygon(PackedVector2Array([c, c + Vector2(-r * 0.76, -r * 0.46), c + Vector2(-r * 0.76, r * 0.46)]), col)
			canvas.draw_colored_polygon(PackedVector2Array([c, c + Vector2(r * 0.76, -r * 0.46), c + Vector2(r * 0.76, r * 0.46)]), col)
			canvas.draw_circle(c, r * 0.22, Color.WHITE)
		"jungle_forest":
			var leaf := PackedVector2Array([
				c + Vector2(-r * 0.68, r * 0.56), c + Vector2(-r * 0.44, -r * 0.36),
				c + Vector2(r * 0.68, -r * 0.64), c + Vector2(r * 0.38, r * 0.38),
			])
			canvas.draw_colored_polygon(leaf, col)
			canvas.draw_line(c + Vector2(-r * 0.58, r * 0.48), c + Vector2(r * 0.48, -r * 0.46), Color(1, 1, 1, 0.65), maxf(2.0, r * 0.13), true)
		"sky_castle":
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.64, -r * 0.12), Vector2(r * 1.28, r * 0.82)), col)
			for k in 3:
				canvas.draw_rect(Rect2(c + Vector2(-r * 0.64 + float(k) * r * 0.46, -r * 0.48), Vector2(r * 0.34, r * 0.38)), col)
			canvas.draw_circle(c + Vector2(0, r * 0.36), r * 0.22, Color.WHITE)
		_:
			canvas.draw_circle(c, r * 0.5, col)


## Intuitive low <-> high visual pictograms for Cat Creator Shape sliders.
static func draw_shape_picto(canvas: CanvasItem, prop: String, c: Vector2, r: float, high: bool, col: Color) -> void:
	match prop:
		"size":
			var sc := 0.92 if high else 0.52
			draw_icon(canvas, "cat", c, r * sc, col)
		"chubby":
			var rx := r * (0.86 if high else 0.42)
			var ry := r * 0.62
			var pts := PackedVector2Array()
			for i in 16:
				var a := TAU * float(i) / 16.0
				pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
			canvas.draw_colored_polygon(pts, col)
		"leg_length":
			var ly := r * (0.76 if high else 0.30)
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.56, -r * 0.50), Vector2(r * 1.12, r * 0.42)), col)
			canvas.draw_line(c + Vector2(-r * 0.34, -r * 0.10), c + Vector2(-r * 0.34, ly), col, maxf(2.6, r * 0.22), true)
			canvas.draw_line(c + Vector2(r * 0.34, -r * 0.10), c + Vector2(r * 0.34, ly), col, maxf(2.6, r * 0.22), true)
		"fur_length", "ruff", "tail_fluff":
			if high:
				for i in 8:
					var a := TAU * float(i) / 8.0
					canvas.draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.42, r * 0.32, col)
				canvas.draw_circle(c, r * 0.46, col)
			else:
				canvas.draw_circle(c, r * 0.54, col)
		"tail_length":
			var len_x := r * (0.84 if high else 0.36)
			canvas.draw_circle(c + Vector2(-r * 0.44, r * 0.16), r * 0.34, col)
			canvas.draw_arc(c + Vector2(-r * 0.12, r * 0.16), len_x, -1.1, 0.2, 12, col, maxf(3.0, r * 0.26), true)
		"head_size":
			var hr := r * (0.76 if high else 0.42)
			canvas.draw_circle(c + Vector2(0, -r * 0.06), hr, col)
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.36, r * 0.36), Vector2(r * 0.72, r * 0.34)), col.darkened(0.12))
		"eye_size":
			var er := r * (0.68 if high else 0.32)
			canvas.draw_circle(c, er, col)
			canvas.draw_circle(c + Vector2(-er * 0.26, -er * 0.24), er * 0.28, Color.WHITE)
		"ear_size":
			var eh := r * (0.88 if high else 0.40)
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.52, r * 0.48), c + Vector2(0, r * 0.48 - eh * 1.4), c + Vector2(r * 0.52, r * 0.48)]), col)
		"ear_fold":
			if high:
				canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.62, r * 0.24), c + Vector2(-r * 0.10, -r * 0.26), c + Vector2(r * 0.62, r * 0.36)]), col)
			else:
				canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.46, r * 0.48), c + Vector2(0, -r * 0.70), c + Vector2(r * 0.46, r * 0.48)]), col)
		"ear_tufts":
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.46, r * 0.52), c + Vector2(0, -r * 0.48), c + Vector2(r * 0.46, r * 0.52)]), col)
			if high:
				canvas.draw_line(c + Vector2(0, -r * 0.48), c + Vector2(-r * 0.24, -r * 0.86), col, maxf(2.2, r * 0.18), true)
				canvas.draw_line(c + Vector2(0, -r * 0.48), c + Vector2(r * 0.24, -r * 0.86), col, maxf(2.2, r * 0.18), true)
		"face_flat":
			canvas.draw_circle(c + Vector2(-r * 0.14, 0), r * 0.54, col)
			if not high:
				canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.24, -r * 0.24), c + Vector2(r * 0.78, 0.0), c + Vector2(r * 0.24, r * 0.24)]), col)
		_:
			canvas.draw_circle(c, r * (0.68 if high else 0.36), col)


class _GlyphCtrl extends Control:
	var kind := "close"
	var glyph_color := Color.WHITE
	var icon_scale := 0.44

	func _draw() -> void:
		var r := minf(size.x, size.y) * icon_scale
		KidUi.draw_icon(self, kind, Vector2(size.x * 0.5, (size.y - 4.0) * 0.5), r, glyph_color)


class _IconPillContent extends Control:
	var icon_kind := "play"
	var short_text := "GO!"
	var fill := UiTheme.MINT
	var font_sz := 24

	func _draw() -> void:
		var cy := (size.y - 6.0) * 0.5
		var ir := clampf(size.y * 0.24, 11.0, 18.0)
		var fb := UiTheme.font_bold()
		if short_text == "":
			KidUi.draw_icon(self, icon_kind, Vector2(size.x * 0.5, cy), ir * 1.15, Color.WHITE)
			return
		var tw := fb.get_string_size(short_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
		var gap := 12.0
		var total := ir * 2.0 + gap + tw
		var x0 := (size.x - total) * 0.5
		KidUi.draw_icon(self, icon_kind, Vector2(x0 + ir, cy), ir, Color.WHITE)
		KidUi.draw_puffy(self, Vector2(x0 + ir * 2.0 + gap, cy + float(font_sz) * 0.35), short_text,
			HORIZONTAL_ALIGNMENT_LEFT, tw + 12.0, font_sz, Color.WHITE, fill.darkened(0.55), {"depth": 2.0, "outline": 4, "shadow": 0.18})

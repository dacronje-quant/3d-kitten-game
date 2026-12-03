class_name KidUi
extends RefCounted
## The picture-first pieces every menu is made of, so a five-year-old can play
## without reading: the round X, GO! / AGAIN / HOME buttons, icon + number
## counters, padlocks and stamps for what's still locked, and one set of icons.
## (UiTheme has the look they're drawn with, UiStage the live 3D models.)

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


## The round coral X every menu has instead of a "Done" or "Leave" button.
static func make_close_x(cb: Callable, diameter := 64.0) -> Button:
	var b := UiTheme.close_button(diameter * 0.5)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(cb)
	return b


## A squishy button that says what it does with a picture and one short word
## (GO!, AGAIN, HOME, NEXT).
static func make_icon_pill(icon_kind: String, short_text: String, fill: Color, cb: Callable,
		min_sz := Vector2(220, 76), font_sz := 32, glint := false) -> Button:
	var b := Button.new()
	b.text = ""
	b.custom_minimum_size = min_sz
	b.size = min_sz
	var rad := int(min_sz.y * 0.42)
	var depth := clampf(min_sz.y * 0.11, 6.0, 11.0)
	UiTheme.style_button(b, fill, {"radius": rad, "depth": depth, "font_size": font_sz, "stitch": glint, "stitch_inset": 8.0, "shadow": 12 if min_sz.y > 70.0 else 8})
	var row := _IconPillContent.new()
	row.name = "Pill"
	row.icon_kind = icon_kind
	row.short_text = short_text
	row.fill = fill
	row.font_sz = font_sz
	row.depth = depth
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	if glint:
		UiTheme.add_glint(b, float(rad), depth, 2.8)
	b.pressed.connect(cb)
	return b


## A golden padlock on a round white pin.
static func draw_lock_pin(canvas: CanvasItem, c: Vector2, r := 18.0) -> void:
	UiTheme.draw_gloss_circle(canvas, c, r, Color(1.0, 0.98, 0.94), Color.WHITE, false, 0.0, 2.0)
	draw_icon(canvas, "lock", c, r * 0.66, Color(0.98, 0.68, 0.14))


## A fat counter: a 3D picture and a number, nothing else.
static func draw_counter_pill(canvas: CanvasItem, rect: Rect2, icon_kind: String, value_txt: String,
		fill: Color, edge: Color, font_sz := 29) -> void:
	var h := rect.size.y
	UiTheme.draw_story_rect(canvas, rect, fill, Color.WHITE, int(h * 0.48), clampf(h * 0.12, 5.0, 8.0), {"border_w": 4, "shadow": 8})
	var cy := rect.position.y + h * 0.44
	var ir := h * 0.44
	draw_icon(canvas, icon_kind, Vector2(rect.position.x + ir + h * 0.18, cy), ir * (0.74 if icon_kind == "heart" else 1.0), UiTheme.CORAL if icon_kind == "heart" else RaceUiArt.GOLD_MID)
	var tx := rect.position.x + ir * 2.0 + h * 0.20
	UiTheme.draw_puffy(canvas, Vector2(tx, cy + float(font_sz) * 0.36), value_txt, HORIZONTAL_ALIGNMENT_CENTER, rect.end.x - tx - h * 0.18, font_sz, Color.WHITE, edge, {"shadow": 0.15})


## What opens something: a padlock, then the island's landmark, or a star or heart
## and how many.
static func draw_lock_hint(canvas: CanvasItem, c: Vector2, r: float, icon_kind: String, num := "") -> void:
	var fs := int(r * 1.7)
	var nw := UiTheme.font_bold().get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if num != "" else 0.0
	var w := r * 4.5 + (nw + r * 0.4 if num != "" else 0.0)
	var x := c.x - w * 0.5
	draw_icon(canvas, "lock", Vector2(x + r, c.y), r, Color(0.98, 0.70, 0.18))
	var col: Color = BIOME_TINTS.get(icon_kind, UiTheme.CORAL if icon_kind == "heart" else RaceUiArt.GOLD_MID)
	draw_icon(canvas, icon_kind, Vector2(x + r * 3.4, c.y), r * 1.12, col)
	if num != "":
		UiTheme.draw_puffy(canvas, Vector2(x + r * 4.75, c.y + fs * 0.36), num, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE, Color(0.40, 0.42, 0.60), {"shadow": 0.0})


## Round race badge: flag = a race, rings = points, crown = last cat standing.
static func draw_format_badge(canvas: CanvasItem, c: Vector2, r: float, fmt: int) -> void:
	var col: Color = [UiTheme.MINT, UiTheme.AQUA, UiTheme.LAVENDER][clampi(fmt, 0, 2)]
	UiTheme.draw_gloss_circle(canvas, c, r, col, Color.WHITE, false, 0.0, 3.0)
	draw_icon(canvas, ["flag", "target", "crown"][clampi(fmt, 0, 2)], c, r * 0.62, Color.WHITE)


## What's still missing, as a padlock and stamps to fill ("visit two islands").
static func draw_stamp_slots(canvas: CanvasItem, rect: Rect2, have: int, need: int, icon_kind := "island") -> void:
	var cy := rect.position.y + (rect.size.y - 6.0) * 0.5
	var r := rect.size.y * 0.34
	var gap := r * 2.4
	var x := rect.get_center().x - gap * float(need) * 0.5
	draw_icon(canvas, "lock", Vector2(x - r * 0.4, cy), r * 0.9, Color(0.98, 0.68, 0.14))
	for i in need:
		var sc := Vector2(x + gap * (float(i) + 0.85), cy)
		if i < have:
			UiTheme.draw_gloss_circle(canvas, sc, r, UiTheme.MINT, Color.WHITE, false, 0.0, 3.0)
			draw_icon(canvas, "check", sc, r * 0.62, Color.WHITE)
		else:
			UiTheme.draw_disc(canvas, sc + Vector2(0, 2), r, Color(0.50, 0.44, 0.66, 0.30))
			UiTheme.draw_disc(canvas, sc, r, Color(1, 1, 1, 0.92))
			canvas.draw_arc(sc, r - 2.0, 0.0, TAU, 36, Color(0.72, 0.66, 0.86), 3.0, true)
			draw_icon(canvas, icon_kind, sc, r * 0.66, Color(0.72, 0.67, 0.84))


## Every menu's picture words. Puffy and lit where that can be rendered (the star,
## fish, yarn and trophy are photos of the real 3D things); otherwise flat.
static func draw_icon(canvas: CanvasItem, kind: String, c: Vector2, r: float, col := Color.WHITE) -> void:
	if kind in ["star", "fish", "yarn", "trophy"] and col != Color.WHITE:
		var t := UiStage.shot(kind)
		if t:
			var q := r * 1.16
			canvas.draw_texture_rect(t, Rect2(c - Vector2(q, q), Vector2(q, q) * 2.0), false)
			return
	var art := func(ci: CanvasItem, at: Vector2, s: float) -> void: draw_icon_flat(ci, kind, at, s, Color(col, 1.0))
	if not UiPuff.draw(canvas, "kid_%s_%s" % [kind, col.to_html(false)], c, r * 2.0, 2.0, art, col.a):
		draw_icon_flat(canvas, kind, c, r, col)


## The drawings behind draw_icon(), as plain shapes (`r` = half their size).
static func draw_icon_flat(canvas: CanvasItem, kind: String, c: Vector2, r: float, col := Color.WHITE) -> void:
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
			var sand := PackedVector2Array()
			for n in 24:
				var a := TAU * float(n) / 24.0
				sand.append(c + Vector2(cos(a) * r * 0.88, r * 0.58 + sin(a) * r * 0.30))
			canvas.draw_colored_polygon(sand, col)
			canvas.draw_line(c + Vector2(0, r * 0.45), c + Vector2(0, -r * 0.20), col.darkened(0.22), r * 0.22, true)
			for p: Vector2 in [Vector2(-0.32, -0.30), Vector2(0.32, -0.30), Vector2(0.0, -0.56)]:
				canvas.draw_circle(c + p * r, r * 0.36, col)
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
			var shell := PackedVector2Array()
			for n in 15:
				var a := PI + PI * float(n) / 14.0
				shell.append(c + Vector2(-r * 0.14 + cos(a) * r * 0.66, r * 0.28 + sin(a) * r * 0.78))
			canvas.draw_colored_polygon(shell, col)
			canvas.draw_circle(c + Vector2(r * 0.70, -r * 0.02), r * 0.26, col)
			canvas.draw_line(c + Vector2(r * 0.36, r * 0.22), c + Vector2(r * 0.64, r * 0.08), col, r * 0.24, true)
			for x: float in [-0.52, 0.24]:
				canvas.draw_line(c + Vector2(x * r, r * 0.24), c + Vector2(x * r, r * 0.60), col, r * 0.26, true)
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
			# A scallop shell.
			var shell := PackedVector2Array([c + Vector2(-r * 0.20, r * 0.72), c + Vector2(r * 0.20, r * 0.72)])
			for n in 25:
				var a := lerpf(0.42, -PI - 0.42, float(n) / 24.0)
				shell.append(c + Vector2(cos(a), sin(a)) * r * (0.80 + 0.07 * absf(sin(float(n) * PI / 4.8))) + Vector2(0, r * 0.06))
			canvas.draw_colored_polygon(shell, col)
			for n in 5:
				var a := lerpf(-0.45, -PI + 0.45, float(n) / 4.0)
				canvas.draw_line(c + Vector2(0, r * 0.52), c + Vector2(cos(a) * r * 0.66, sin(a) * r * 0.66 + r * 0.08), col.darkened(0.26), maxf(2.0, r * 0.09), true)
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
			for n in 6:
				var d := Vector2.from_angle(TAU * float(n) / 6.0 + PI / 6.0)
				var side := d.orthogonal()
				canvas.draw_line(c, c + d * r * 0.84, col, r * 0.22, true)
				canvas.draw_circle(c + d * r * 0.84, r * 0.11, col)
				for q: float in [-1.0, 1.0]:
					canvas.draw_line(c + d * r * 0.50, c + d * r * 0.74 + side * q * r * 0.26, col, r * 0.15, true)
			canvas.draw_circle(c, r * 0.26, col)
		"wizards_tower":
			canvas.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-r * 0.68, r * 0.44), c + Vector2(r * 0.08, -r * 0.82), c + Vector2(r * 0.68, r * 0.44),
			]), col)
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.88, r * 0.36), Vector2(r * 1.76, r * 0.24)), col.darkened(0.15))
			RaceUiArt.draw_star5(canvas, c + Vector2(0, r * 0.04), r * 0.24, RaceUiArt.GOLD_LIGHT)
		"fairy_ballet":
			canvas.draw_colored_polygon(PackedVector2Array([c, c + Vector2(-r * 0.76, -r * 0.46), c + Vector2(-r * 0.76, r * 0.46)]), col)
			canvas.draw_colored_polygon(PackedVector2Array([c, c + Vector2(r * 0.76, -r * 0.46), c + Vector2(r * 0.76, r * 0.46)]), col)
			canvas.draw_circle(c, r * 0.22, Color.WHITE)
		"jungle_forest":
			var leaf := SchoolDiorama.outline(3)
			for n in leaf.size():
				leaf[n] = c + leaf[n] * r * 1.95
			canvas.draw_colored_polygon(leaf, col)
			canvas.draw_line(c + Vector2(-r * 0.74, r * 0.82), c + Vector2(r * 0.40, -r * 0.46), col.darkened(0.30), maxf(2.0, r * 0.13), true)
		"sky_castle":
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.64, -r * 0.12), Vector2(r * 1.28, r * 0.82)), col)
			for k in 3:
				canvas.draw_rect(Rect2(c + Vector2(-r * 0.64 + float(k) * r * 0.46, -r * 0.48), Vector2(r * 0.34, r * 0.38)), col)
			canvas.draw_circle(c + Vector2(0, r * 0.36), r * 0.22, Color.WHITE)
		_:
			canvas.draw_circle(c, r * 0.5, col)


## Little and lots, as pictures, for each end of a Cat Creator slider.
static func draw_shape_picto(canvas: CanvasItem, prop: String, c: Vector2, r: float, high: bool, col: Color) -> void:
	var art := func(ci: CanvasItem, at: Vector2, s: float) -> void: _shape_flat(ci, prop, at, s, high, col)
	if not UiPuff.draw(canvas, "shape_%s_%s" % [prop, high], c, r * 2.0, 2.0, art):
		_shape_flat(canvas, prop, c, r, high, col)


static func _shape_flat(canvas: CanvasItem, prop: String, c: Vector2, r: float, high: bool, col: Color) -> void:
	match prop:
		"size":
			var sc := 0.92 if high else 0.52
			draw_icon_flat(canvas, "cat", c, r * sc, col)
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


class _IconPillContent extends Control:
	var icon_kind := "play"
	var short_text := "GO!"
	var fill := UiTheme.MINT
	var font_sz := 32
	var depth := 8.0

	func _ready() -> void:
		var b := get_parent() as Button
		b.button_down.connect(queue_redraw)
		b.button_up.connect(queue_redraw)

	func _draw() -> void:
		var b := get_parent() as Button
		var down := b.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]
		var cy := (size.y - depth) * 0.5 + (depth * 0.7 if down else 0.0)
		var ir := size.y * 0.25
		if short_text == "":
			KidUi.draw_icon(self, icon_kind, Vector2(size.x * 0.5, cy), ir * 1.2, Color.WHITE)
			return
		var gap := size.y * 0.16
		var fs := UiTheme.fit_size(short_text, font_sz, size.x - ir * 2.0 - gap - 36.0)
		var tw := UiTheme.font_bold().get_string_size(short_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var x0 := (size.x - (ir * 2.0 + gap + tw)) * 0.5
		KidUi.draw_icon(self, icon_kind, Vector2(x0 + ir, cy), ir, Color.WHITE)
		UiTheme.draw_puffy(self, Vector2(x0 + ir * 2.0 + gap, cy + fs * 0.35), short_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE, fill.darkened(0.55), {"shadow": 0.18})

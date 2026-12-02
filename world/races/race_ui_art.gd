class_name RaceUiArt
extends RefCounted
## Rich procedural storybook vector illustrations & gleaming medallions for
## Whisker Isles Paw Prix (medals, trophies, crowns, format pills, outfit
## sunburst showcases, and animated bespoke artwork for all 9 courses + Cup).
## Zero per-frame allocations in _draw().

const GOLD_LIGHT := Color(1.0, 0.90, 0.36)
const GOLD_MID := Color(0.98, 0.72, 0.16)
const GOLD_DEEP := Color(0.76, 0.46, 0.06)
const SILVER_LIGHT := Color(0.94, 0.97, 1.0)
const SILVER_MID := Color(0.74, 0.80, 0.90)
const SILVER_DEEP := Color(0.46, 0.52, 0.64)
const BRONZE_LIGHT := Color(0.96, 0.72, 0.48)
const BRONZE_MID := Color(0.84, 0.52, 0.28)
const BRONZE_DEEP := Color(0.56, 0.30, 0.12)


## Crisp sticker-style outlined bold text (never flat or bare).
static func draw_sticker_text(canvas: CanvasItem, font: Font, pos: Vector2, text: String,
		align: HorizontalAlignment, w: float, fs: int, fill := Color.WHITE,
		outline := Color(0.18, 0.11, 0.30, 0.90), outline_w := 6) -> void:
	if font == UiTheme.font_bold():
		UiTheme.draw_puffy(canvas, pos, text, align, w, fs, fill, Color(outline, 1.0), {"outline": clampi(outline_w, 3, 16), "shadow": 0.18})
		return
	canvas.draw_string_outline(font, pos, text, align, w, fs, outline_w, outline)
	canvas.draw_string(font, pos, text, align, w, fs, fill)


static func draw_star5(canvas: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	if r <= 0.5:
		return
	var pts := PackedVector2Array()
	for i in 10:
		var a := TAU * float(i) / 10.0 - PI * 0.5
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.46))
	canvas.draw_colored_polygon(pts, col)


static func draw_sparkle4(canvas: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	if r <= 0.5:
		return
	var pts := PackedVector2Array()
	for i in 8:
		var a := TAU * float(i) / 8.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.28))
	canvas.draw_colored_polygon(pts, col)


## Gleaming multi-layered vector medal (1=Gold, 2=Silver, 3=Bronze, 0=Empty).
static func draw_medal(canvas: CanvasItem, c: Vector2, r: float, tier: int, t := 0.0) -> void:
	if tier > 0:
		var pic := UiStage.shot("medal%d" % tier)
		if pic:
			# The picture includes the ribbon, so the coin sits low in it.
			var side := r * 2.75
			var pr := Rect2(c + Vector2(-side * 0.5, -side * 0.645), Vector2(side, side))
			canvas.draw_texture_rect(pic, Rect2(pr.position + Vector2(0, r * 0.12), pr.size), false, Color(0.10, 0.05, 0.22, 0.22))
			canvas.draw_texture_rect(pic, pr, false)
			if tier == 1 and t > 0.0:
				var sp1 := 0.5 + 0.5 * sin(t * 4.5)
				draw_sparkle4(canvas, c + Vector2(r * 0.70, -r * 0.55), r * 0.36 * sp1, Color(1.0, 1.0, 0.92))
			return
	if tier <= 0:
		canvas.draw_circle(c + Vector2(0, 2.0), r, Color(0.20, 0.15, 0.30, 0.14))
		canvas.draw_circle(c, r, Color(0.92, 0.89, 0.94, 0.72))
		for k in 12:
			var a0 := TAU * float(k) / 12.0
			var a1 := a0 + TAU / 22.0
			canvas.draw_arc(c, r - 2.0, a0, a1, 4, Color(0.68, 0.62, 0.78, 0.85), 2.4, true)
		draw_star5(canvas, c, r * 0.44, Color(0.76, 0.72, 0.82, 0.80))
		return

	var light := GOLD_LIGHT
	var mid := GOLD_MID
	var deep := GOLD_DEEP
	var rib_col := UiTheme.CORAL
	var rank_txt := "1"
	if tier == 2:
		light = SILVER_LIGHT
		mid = SILVER_MID
		deep = SILVER_DEEP
		rib_col = UiTheme.AQUA
		rank_txt = "2"
	elif tier == 3:
		light = BRONZE_LIGHT
		mid = BRONZE_MID
		deep = BRONZE_DEEP
		rib_col = UiTheme.MINT
		rank_txt = "3"

	# Dual ribbon tails behind the disc.
	var ry := r * 0.55
	var rh := r * 0.86
	var rw := r * 0.44
	for sx: float in [-1.0, 1.0]:
		var x0 := c.x + sx * r * 0.12
		var x1 := c.x + sx * (r * 0.12 + rw)
		var xm := (x0 + x1) * 0.5
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(x0, c.y + ry), Vector2(x1, c.y + ry),
			Vector2(x1 + sx * r * 0.16, c.y + ry + rh),
			Vector2(xm + sx * r * 0.08, c.y + ry + rh * 0.74),
			Vector2(x0 - sx * r * 0.02, c.y + ry + rh),
		]), rib_col.darkened(0.16 if sx < 0.0 else 0.0))

	# Drop shadow + 3D bottom lip.
	canvas.draw_circle(c + Vector2(0, r * 0.16 + 2.0), r + 1.5, Color(0.10, 0.06, 0.20, 0.28))
	canvas.draw_circle(c + Vector2(0, r * 0.12), r, deep)
	# Metallic rim + main face.
	canvas.draw_circle(c, r, mid)
	canvas.draw_circle(c, r * 0.80, light)
	canvas.draw_circle(c + Vector2(0, r * 0.06), r * 0.72, mid)
	# Glossy top crescent.
	var shine := PackedVector2Array()
	for i in 14:
		var a := TAU * float(i) / 14.0
		shine.append(c + Vector2(cos(a) * r * 0.56, -r * 0.34 + sin(a) * r * 0.26))
	canvas.draw_colored_polygon(shine, Color(1.0, 1.0, 1.0, 0.38))
	canvas.draw_arc(c, r, 0.0, TAU, 28, Color.WHITE, maxf(1.8, r * 0.10), true)

	# Center rank numeral or star (star if small icon).
	if r >= 16.0:
		var fb := UiTheme.font_bold()
		var fs := int(r * 1.05)
		draw_sticker_text(canvas, fb, Vector2(c.x - r, c.y + float(fs) * 0.36), rank_txt,
			HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color.WHITE, deep, maxi(3, int(r * 0.18)))
	else:
		draw_star5(canvas, c, r * 0.48, Color.WHITE)

	# Animated sparkle twinkle on Gold medals.
	if tier == 1 and r >= 14.0:
		var sp := 0.55 + 0.45 * sin(t * 4.5)
		draw_sparkle4(canvas, c + Vector2(r * 0.66, -r * 0.62), r * 0.34 * sp, Color(1.0, 1.0, 0.92))


## Chunky golden trophy chalice with cute cat-ear handles.
static func draw_trophy(canvas: CanvasItem, c: Vector2, s: float, col := GOLD_MID) -> void:
	if col == GOLD_MID:
		var pic := UiStage.shot("trophy")
		if pic:
			var side := 66.0 * s
			canvas.draw_texture_rect(pic, Rect2(c - Vector2(side, side) * 0.5 + Vector2(0, 3.0 * s), Vector2(side, side)), false, Color(0.10, 0.05, 0.22, 0.22))
			canvas.draw_texture_rect(pic, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), false)
			return
	var hi := col.lightened(0.32)
	var dk := col.darkened(0.34)
	# Subtle flat elliptical shadow under pedestal.
	var sh := PackedVector2Array()
	for i in 16:
		var a := TAU * float(i) / 16.0
		sh.append(c + Vector2(cos(a) * 18.0 * s, 27.0 * s + sin(a) * 4.5 * s))
	canvas.draw_colored_polygon(sh, Color(0.10, 0.06, 0.20, 0.22))
	# Cat-ear handles.
	for sx: float in [-1.0, 1.0]:
		canvas.draw_arc(c + Vector2(sx * 20.0 * s, -6.0 * s), 10.5 * s,
			(-PI * 0.55 if sx > 0.0 else PI * 0.45), (PI * 0.55 if sx > 0.0 else PI * 1.55),
			14, col, maxf(3.0, 5.0 * s), true)
	# Pedestal base & stem.
	canvas.draw_rect(Rect2(c + Vector2(-5.5, 8.0) * s, Vector2(11.0, 13.0) * s), dk)
	canvas.draw_rect(Rect2(c + Vector2(-17.0, 19.0) * s, Vector2(34.0, 9.0) * s), dk)
	canvas.draw_rect(Rect2(c + Vector2(-15.0, 17.5) * s, Vector2(30.0, 6.0) * s), col)
	# Cup body.
	var cup := PackedVector2Array([
		c + Vector2(-21.0, -24.0) * s, c + Vector2(21.0, -24.0) * s,
		c + Vector2(16.0, 2.0) * s, c + Vector2(8.0, 11.0) * s,
		c + Vector2(-8.0, 11.0) * s, c + Vector2(-16.0, 2.0) * s,
	])
	canvas.draw_colored_polygon(cup, col)
	# Top rim & highlight.
	canvas.draw_rect(Rect2(c + Vector2(-23.0, -27.0) * s, Vector2(46.0, 6.5) * s), hi)
	canvas.draw_colored_polygon(PackedVector2Array([
		c + Vector2(-14.0, -19.0) * s, c + Vector2(-6.0, -19.0) * s,
		c + Vector2(-8.0, 3.0) * s, c + Vector2(-12.0, 1.0) * s,
	]), Color(1.0, 1.0, 1.0, 0.36))
	draw_star5(canvas, c + Vector2(0, -6.0) * s, 9.0 * s, Color.WHITE)


## Royal 3-point golden crown (lit or dormant silhouette).
static func draw_crown(canvas: CanvasItem, c: Vector2, s: float, lit := true) -> void:
	if lit:
		var pic := UiStage.shot("crown")
		if pic:
			var side := 52.0 * s
			canvas.draw_texture_rect(pic, Rect2(c - Vector2(side, side) * 0.5 + Vector2(0, 2.5 * s), Vector2(side, side)), false, Color(0.10, 0.05, 0.22, 0.22))
			canvas.draw_texture_rect(pic, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), false)
			return
	var fill := GOLD_MID if lit else Color(0.76, 0.72, 0.82, 0.72)
	var rim := Color.WHITE if lit else Color(1, 1, 1, 0.45)
	if lit:
		canvas.draw_circle(c, 22.0 * s, Color(1.0, 0.86, 0.30, 0.25))
	var pts := PackedVector2Array([
		c + Vector2(-18.0, 10.0) * s, c + Vector2(-21.0, -10.0) * s,
		c + Vector2(-9.0, -1.0) * s, c + Vector2(0.0, -16.0) * s,
		c + Vector2(9.0, -1.0) * s, c + Vector2(21.0, -10.0) * s,
		c + Vector2(18.0, 10.0) * s,
	])
	canvas.draw_colored_polygon(pts, fill)
	canvas.draw_polyline(pts + PackedVector2Array([pts[0]]), rim, maxf(1.8, 2.4 * s), true)
	if lit:
		canvas.draw_circle(c + Vector2(0, 4.0) * s, 3.8 * s, UiTheme.CORAL)
		canvas.draw_circle(c + Vector2(-10.0, 4.5) * s, 3.0 * s, UiTheme.AQUA)
		canvas.draw_circle(c + Vector2(10.0, 4.5) * s, 3.0 * s, UiTheme.MINT)
		for pt in [Vector2(-21.0, -11.0), Vector2(0.0, -17.0), Vector2(21.0, -11.0)]:
			canvas.draw_circle(c + (pt as Vector2) * s, 3.2 * s, GOLD_LIGHT)


## Format pill sticker (Obstacle Run / Survival / Points Race).
static func draw_format_pill(canvas: CanvasItem, rect: Rect2, fmt: int) -> void:
	var col := UiTheme.MINT
	var label := "OBSTACLE RUN"
	if fmt == RaceDefs.Format.SURVIVAL:
		col = UiTheme.LAVENDER
		label = "SURVIVAL"
	elif fmt == RaceDefs.Format.POINTS:
		col = UiTheme.AQUA
		label = "POINTS RACE"
	UiTheme.draw_story_rect(canvas, rect, col, Color.WHITE, int(rect.size.y * 0.48), 4.0, {"shadow": 5, "border_w": 2})
	var ic := Vector2(rect.position.x + 22.0, rect.position.y + (rect.size.y - 4.0) * 0.5)
	if fmt == RaceDefs.Format.RUN:
		_draw_mini_flag(canvas, ic, 0.85)
	elif fmt == RaceDefs.Format.SURVIVAL:
		draw_star5(canvas, ic, 9.0, Color.WHITE)
	else:
		canvas.draw_arc(ic, 8.5, 0.0, TAU, 18, Color.WHITE, 2.8, true)
		canvas.draw_circle(ic, 3.5, GOLD_LIGHT)
	var fb := UiTheme.font_bold()
	var fs := clampi(int(rect.size.y * 0.42), 12, 16)
	draw_sticker_text(canvas, fb, Vector2(rect.position.x + 34.0, rect.position.y + (rect.size.y - 4.0) * 0.5 + float(fs) * 0.36),
		label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 42.0, fs, Color.WHITE, col.darkened(0.45), 4)


## Cute stylized cat-head marker (used on progress bars & leaderboard rows).
static func draw_cat_dot(canvas: CanvasItem, c: Vector2, r: float, fur: Color, is_player := false) -> void:
	var rim := GOLD_LIGHT if is_player else Color.WHITE
	for sx: float in [-1.0, 1.0]:
		canvas.draw_colored_polygon(PackedVector2Array([
			c + Vector2(sx * r * 0.92, -r * 0.15),
			c + Vector2(sx * r * 0.72, -r * 1.28),
			c + Vector2(sx * r * 0.18, -r * 0.72),
		]), rim)
		canvas.draw_colored_polygon(PackedVector2Array([
			c + Vector2(sx * r * 0.78, -r * 0.22),
			c + Vector2(sx * r * 0.65, -r * 1.05),
			c + Vector2(sx * r * 0.25, -r * 0.68),
		]), fur)
	canvas.draw_circle(c, r + 1.8, rim)
	canvas.draw_circle(c, r, fur)
	var ink := Color(0.20, 0.14, 0.30)
	canvas.draw_circle(c + Vector2(-r * 0.34, -r * 0.10), maxf(1.5, r * 0.15), ink)
	canvas.draw_circle(c + Vector2(r * 0.34, -r * 0.10), maxf(1.5, r * 0.15), ink)
	canvas.draw_circle(c + Vector2(0, r * 0.15), maxf(1.3, r * 0.12), Color(1.0, 0.54, 0.64))


## Glowing sunburst medallion showing the real OutfitIcons render of a reward.
static func draw_outfit_medallion(canvas: CanvasItem, c: Vector2, r: float, item_id: String, t := 0.0, owned := false) -> void:
	var item := OutfitCatalog.get_item(item_id)
	var rar_col: Color = OutfitCatalog.RARITY_COLORS[int(item.get("rarity", 0))] if not item.is_empty() else UiTheme.GOLD
	# Rotating sunburst rays.
	for i in 10:
		var a := TAU * float(i) / 10.0 + t * 0.55
		var d := Vector2(cos(a), sin(a))
		canvas.draw_line(c + d * (r * 0.62), c + d * (r * 1.24), Color(rar_col.r, rar_col.g, rar_col.b, 0.26), 4.0, true)
	UiTheme.draw_gloss_circle(canvas, c, r, rar_col.lerp(Color.WHITE, 0.58), rar_col, false, 0.35, 5.0)
	canvas.draw_arc(c, r - 3.0, 0.0, TAU, 28, Color.WHITE, 2.2, true)
	var pic := OutfitIcons.icon(item_id)
	if pic:
		var side := r * 1.58
		canvas.draw_texture_rect(pic, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), false, Color(1, 1, 1, OutfitIcons.fade(item_id)))
	elif not item.is_empty():
		WardrobeUI.draw_slot_icon(canvas, int(item.slot), c, r / 44.0, item.colors, str(item.get("shape", "")))
	if owned:
		var bc := c + Vector2(r * 0.72, -r * 0.72)
		canvas.draw_circle(bc + Vector2(0, 2.0), 13.0, UiTheme.MINT.darkened(0.32))
		canvas.draw_circle(bc, 13.0, UiTheme.MINT)
		canvas.draw_arc(bc, 13.0, 0.0, TAU, 18, Color.WHITE, 2.2, true)
		canvas.draw_polyline(PackedVector2Array([bc + Vector2(-5.5, 0.0), bc + Vector2(-1.5, 4.5), bc + Vector2(6.0, -4.5)]), Color.WHITE, 3.0, true)


## Tiny crisp icon for 2-word Race Card tip pills.
static func draw_tip_icon(canvas: CanvasItem, kind: String, c: Vector2, r: float, accent: Color) -> void:
	canvas.draw_circle(c, r, accent)
	canvas.draw_arc(c, r, 0.0, TAU, 18, Color.WHITE, 1.8, true)
	_tip(canvas, kind, c, r, Color.WHITE, 1.0)


## The same picture, chunky and with a drop shadow, for a big round badge.
static func draw_tip_glyph(canvas: CanvasItem, kind: String, c: Vector2, r: float) -> void:
	_tip(canvas, kind, c + Vector2(0, r * 0.10), r * 1.08, Color(0.12, 0.05, 0.24, 0.35), r / 11.0)
	_tip(canvas, kind, c, r * 1.08, Color.WHITE, r / 11.0)


static func _tip(canvas: CanvasItem, kind: String, c: Vector2, r: float, w: Color, lw: float) -> void:
	var solid := w.a > 0.9
	var th := 2.6 * lw
	match kind:
		"door":
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.40, -r * 0.56), Vector2(r * 0.80, r * 1.12)), w)
			if solid:
				canvas.draw_circle(c + Vector2(r * 0.20, 0.0), 1.8 * lw, Color(0.30, 0.18, 0.46))
		"gate":
			# A wall with arrows: it goes up and down.
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.58, r * 0.02), Vector2(r * 0.62, r * 0.52)), w)
			for sy: float in [-1.0, 1.0]:
				var tip := c + Vector2(r * 0.36, sy * r * 0.58)
				canvas.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-r * 0.26, -sy * r * 0.34), tip + Vector2(r * 0.26, -sy * r * 0.34)]), w)
			canvas.draw_line(c + Vector2(r * 0.36, -r * 0.3), c + Vector2(r * 0.36, r * 0.3), w, th, true)
		"spin":
			canvas.draw_arc(c, r * 0.46, 0.2, TAU - 0.9, 20, w, th, true)
			var e := c + Vector2(cos(-0.9), sin(-0.9)) * r * 0.46
			canvas.draw_colored_polygon(PackedVector2Array([e + Vector2(r * 0.30, r * 0.08), e + Vector2(-r * 0.22, r * 0.20), e + Vector2(r * 0.06, -r * 0.32)]), w)
		"bounce", "boing":
			# A spring with an arrow shooting up.
			var pts := PackedVector2Array()
			for i in 6:
				pts.append(c + Vector2(r * (0.34 if i % 2 == 0 else -0.34), r * (0.62 - 0.13 * float(i))))
			canvas.draw_polyline(pts, w, th * 0.9, true)
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.66), c + Vector2(r * 0.36, -r * 0.18), c + Vector2(-r * 0.36, -r * 0.18)]), w)
		"hop":
			# A jump over a bar.
			canvas.draw_arc(c + Vector2(0, r * 0.22), r * 0.50, PI * 1.02, PI * 1.86, 14, w, th, true)
			var h := c + Vector2(r * 0.46, r * 0.04)
			canvas.draw_colored_polygon(PackedVector2Array([h + Vector2(r * 0.20, -r * 0.16), h + Vector2(r * 0.08, r * 0.28), h + Vector2(-r * 0.26, -r * 0.02)]), w)
			canvas.draw_line(c + Vector2(-r * 0.30, r * 0.44), c + Vector2(r * 0.30, r * 0.44), w, th * 1.25, true)
		"slide":
			canvas.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.56, -r * 0.44), c + Vector2(-r * 0.20, -r * 0.30), c + Vector2(r * 0.16, r * 0.26), c + Vector2(r * 0.58, r * 0.40)]), w, th * 1.25, true)
			canvas.draw_circle(c + Vector2(r * 0.10, -r * 0.28), r * 0.20, w)
		"split":
			canvas.draw_polyline(PackedVector2Array([c + Vector2(0, r * 0.58), c + Vector2(0, r * 0.10), c + Vector2(-r * 0.38, -r * 0.34)]), w, th, true)
			canvas.draw_line(c + Vector2(0, r * 0.10), c + Vector2(r * 0.38, -r * 0.34), w, th, true)
			for sx: float in [-1.0, 1.0]:
				var q := c + Vector2(sx * r * 0.42, -r * 0.40)
				canvas.draw_colored_polygon(PackedVector2Array([q + Vector2(sx * r * 0.16, -r * 0.20), q + Vector2(sx * r * 0.14, r * 0.22), q + Vector2(-sx * r * 0.26, -r * 0.14)]), w)
		"watch":
			var eye := PackedVector2Array()
			for i in 20:
				var t := TAU * float(i) / 20.0
				eye.append(c + Vector2(cos(t) * r * 0.62, sin(t) * r * 0.38))
			canvas.draw_colored_polygon(eye, w)
			if solid:
				canvas.draw_circle(c, r * 0.24, Color(0.30, 0.18, 0.46))
				canvas.draw_circle(c + Vector2(-r * 0.08, -r * 0.08), r * 0.08, Color.WHITE)
		"ring", "gold_ring":
			canvas.draw_arc(c, r * 0.46, 0.0, TAU, 24, GOLD_LIGHT if kind == "gold_ring" and solid else w, th * 1.35, true)
			if kind == "gold_ring":
				draw_star5(canvas, c, r * 0.26, w)
		"hex", "tile":
			var pts := PackedVector2Array()
			for i in 6:
				var t := TAU * float(i) / 6.0 + (PI / 6.0 if kind == "hex" else 0.0)
				pts.append(c + Vector2(cos(t), sin(t)) * r * 0.58)
			canvas.draw_colored_polygon(pts, w)
		"layers":
			for i in 3:
				var y := -r * 0.36 + float(i) * r * 0.36
				canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.60, y), c + Vector2(0, y - r * 0.20), c + Vector2(r * 0.60, y), c + Vector2(0, y + r * 0.20)]), Color(w, w.a * (1.0 - 0.18 * float(i))))
		"crown":
			if solid:
				draw_crown(canvas, c + Vector2(0, 1.0), r / 24.0, true)
		"trophy":
			if solid:
				draw_trophy(canvas, c + Vector2(0, r * 0.04), r / 31.0)
		"wind":
			for i in 3:
				var y := -r * 0.32 + float(i) * r * 0.32
				var x1 := r * (0.30 + 0.20 * float((i + 1) % 2))
				canvas.draw_line(c + Vector2(-r * 0.55, y), c + Vector2(x1, y), w, th, true)
				canvas.draw_arc(c + Vector2(x1, y - r * 0.13), r * 0.13, -PI * 0.5, PI * 0.5, 8, w, th * 0.8, true)
		_:
			draw_star5(canvas, c, r * 0.46, w)


const SKIES := {
	"home_meadow": [Color(0.38, 0.76, 0.98), Color(0.84, 0.97, 0.80)],
	"beach_bay": [Color(0.20, 0.70, 0.98), Color(0.72, 0.96, 0.96)],
	"mushroom_forest": [Color(0.34, 0.26, 0.68), Color(0.74, 0.54, 0.94)],
	"candy_clouds": [Color(1.0, 0.58, 0.80), Color(1.0, 0.90, 0.84)],
	"snowy_peaks": [Color(0.28, 0.60, 0.96), Color(0.84, 0.95, 1.0)],
	"wizards_tower": [Color(0.20, 0.16, 0.50), Color(0.56, 0.42, 0.92)],
	"fairy_ballet": [Color(0.96, 0.56, 0.82), Color(0.90, 0.84, 1.0)],
	"jungle_forest": [Color(0.20, 0.62, 0.58), Color(0.74, 0.94, 0.62)],
	"sky_castle": [Color(0.36, 0.64, 1.0), Color(1.0, 0.88, 0.62)],
	"whisker_cup": [Color(0.44, 0.30, 0.86), Color(1.0, 0.70, 0.62)],
}


## A window onto the course's sky: deep gradient, turning light rays and soft
## round clouds along the bottom, in a thick glossy frame.
static func draw_course_sky(canvas: CanvasItem, rect: Rect2, course_id: String, t: float, rad := 34) -> void:
	var sky: Array = SKIES.get(course_id, SKIES.home_meadow)
	draw_sky(canvas, rect, sky[0], sky[1], t, rad)


## A glossy window of sky with slow light rays, to stand a 3D scene in front of.
static func draw_sky(canvas: CanvasItem, rect: Rect2, top: Color, bot: Color, t: float, rad := 34) -> void:
	var bw := 6 if rad > 24 else 4
	UiTheme.draw_story_rect(canvas, rect, top, Color.WHITE, rad, 8.0 if rad > 24 else 4.0, {"shadow": 14 if rad > 24 else 4, "border_w": bw, "sheen": 0.0})
	var d := 8.0 if rad > 24 else 4.0
	var inner := Rect2(rect.position, rect.size - Vector2(0, d)).grow(-float(bw))
	var ci := canvas.get_canvas_item()
	StoryBox._shade(ci, inner, float(rad - bw), Color(bot, 0.0), bot, 0.15, 1.0)
	var c := inner.position + inner.size * Vector2(0.5, 0.52)
	var reach := minf(inner.size.x, inner.size.y) * 0.5
	for i in 12:
		var a := TAU * float(i) / 12.0 + t * 0.12
		var p1 := c + Vector2(cos(a), sin(a)) * reach * 0.98
		var p2 := c + Vector2(cos(a + 0.24), sin(a + 0.24)) * reach * 0.98
		canvas.draw_polygon(PackedVector2Array([c, p1, p2]), PackedColorArray([Color(1, 1, 1, 0.34), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0)]))
	# Curved gloss over the glass.
	StoryBox._shade(ci, Rect2(inner.position + Vector2(4, 3), Vector2(inner.size.x - 8.0, inner.size.y * 0.16)), maxf(float(rad - bw) - 4.0, 2.0), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.04), 0.0, 1.0, 10.0)


## Animated bespoke storybook illustration for each of the 9 courses + Whisker Cup.
static func draw_course_art(canvas: CanvasItem, rect: Rect2, course_id: String, t: float) -> void:
	var c := rect.get_center()
	var w := rect.size.x
	var h := rect.size.y
	var sky_top := Color(0.42, 0.78, 1.0)
	var sky_bot := Color(0.84, 0.96, 1.0)
	match course_id:
		"home_meadow":
			sky_top = Color(0.38, 0.76, 0.98)
			sky_bot = Color(0.84, 0.97, 0.88)
		"beach_bay":
			sky_top = Color(0.24, 0.74, 0.98)
			sky_bot = Color(0.76, 0.96, 0.96)
		"mushroom_forest":
			sky_top = Color(0.32, 0.24, 0.62)
			sky_bot = Color(0.62, 0.44, 0.86)
		"candy_clouds":
			sky_top = Color(1.0, 0.66, 0.84)
			sky_bot = Color(1.0, 0.92, 0.86)
		"snowy_peaks":
			sky_top = Color(0.30, 0.62, 0.96)
			sky_bot = Color(0.86, 0.96, 1.0)
		"wizards_tower":
			sky_top = Color(0.16, 0.14, 0.42)
			sky_bot = Color(0.42, 0.30, 0.74)
		"fairy_ballet":
			sky_top = Color(0.96, 0.62, 0.84)
			sky_bot = Color(0.88, 0.84, 1.0)
		"jungle_forest":
			sky_top = Color(0.26, 0.68, 0.62)
			sky_bot = Color(0.76, 0.94, 0.66)
		"sky_castle":
			sky_top = Color(0.44, 0.72, 1.0)
			sky_bot = Color(1.0, 0.90, 0.66)
		"whisker_cup":
			sky_top = Color(0.38, 0.26, 0.74)
			sky_bot = Color(1.0, 0.68, 0.56)

	# Rounded sky backdrop card with soft rounded bottom horizon glow (no sharp corners!).
	var rad := mini(22, int(minf(w, h) * 0.26))
	UiTheme.draw_story_rect(canvas, rect, sky_top, Color.WHITE, rad, 5.0, {"shadow": 7, "border_w": 3, "sheen": 0.16})
	var inner := rect.grow(-5.0)
	inner.size.y -= 5.0
	var sb_bot := StyleBoxFlat.new()
	sb_bot.bg_color = Color(sky_bot.r, sky_bot.g, sky_bot.b, 0.85)
	var irad := maxi(6, rad - 4)
	sb_bot.corner_radius_top_left = 4
	sb_bot.corner_radius_top_right = 4
	sb_bot.corner_radius_bottom_left = irad
	sb_bot.corner_radius_bottom_right = irad
	canvas.draw_style_box(sb_bot, Rect2(Vector2(inner.position.x, inner.position.y + inner.size.y * 0.44), Vector2(inner.size.x, inner.size.y * 0.56)))

	# Soft drifting clouds in the background.
	var drift := sin(t * 0.7) * 5.0
	for k in 2:
		var cc := Vector2(inner.position.x + inner.size.x * (0.26 + k * 0.48) + drift * (1.0 if k == 0 else -1.0), inner.position.y + inner.size.y * 0.22)
		canvas.draw_circle(cc, h * 0.10, Color(1, 1, 1, 0.46))
		canvas.draw_circle(cc + Vector2(h * 0.08, 2), h * 0.08, Color(1, 1, 1, 0.42))
		canvas.draw_circle(cc + Vector2(-h * 0.08, 3), h * 0.075, Color(1, 1, 1, 0.42))

	# Course-specific animated focal artwork!
	match course_id:
		"home_meadow":
			# Clipped sunny grass hill + daisy turntable + bouncing acorn + checkered finish flag.
			var hill := PackedVector2Array()
			hill.append(Vector2(inner.position.x, inner.end.y))
			for i in 15:
				var u := float(i) / 14.0
				var hx := lerpf(inner.position.x, inner.end.x, u)
				var hy := inner.end.y - inner.size.y * (0.24 + 0.16 * sin(u * PI))
				hill.append(Vector2(hx, hy))
			hill.append(inner.end)
			canvas.draw_colored_polygon(hill, Color(0.44, 0.80, 0.38))
			# Daisy turntable disc.
			var dc := Vector2(c.x - w * 0.14, c.y + h * 0.12)
			canvas.draw_circle(dc + Vector2(0, 4), h * 0.21, Color(0.60, 0.40, 0.22))
			canvas.draw_circle(dc, h * 0.19, Color(0.92, 0.78, 0.56))
			for i in 6:
				var a := TAU * float(i) / 6.0 + t * 1.1
				canvas.draw_circle(dc + Vector2(cos(a), sin(a)) * h * 0.10, h * 0.042, Color.WHITE)
			canvas.draw_circle(dc, h * 0.052, GOLD_MID)
			# Plump rolling acorn!
			var ac := Vector2(c.x + w * 0.18, c.y + h * 0.08 + sin(t * 4.5) * 4.0)
			canvas.draw_circle(ac, h * 0.13, Color(0.76, 0.48, 0.24))
			canvas.draw_arc(ac + Vector2(0, -h * 0.05), h * 0.13, PI, TAU, 14, Color(0.44, 0.26, 0.12), h * 0.08, true)
			_draw_mini_flag(canvas, Vector2(c.x + w * 0.28, c.y - h * 0.18), h / 115.0)
		"beach_bay":
			# Turquoise waves + striped beach umbrella + bouncing beach ball!
			canvas.draw_rect(Rect2(Vector2(inner.position.x, c.y + h * 0.08), Vector2(inner.size.x, inner.end.y - (c.y + h * 0.08))), Color(0.20, 0.78, 0.88))
			var uc := Vector2(c.x - w * 0.12, c.y + h * 0.06)
			canvas.draw_line(uc, uc + Vector2(0, h * 0.24), Color.WHITE, 4.0, true)
			for i in 5:
				var a0 := PI + PI * float(i) / 5.0
				var a1 := PI + PI * float(i + 1) / 5.0
				var ucol := UiTheme.CORAL if i % 2 == 0 else Color.WHITE
				canvas.draw_colored_polygon(PackedVector2Array([uc, uc + Vector2(cos(a0), sin(a0)) * h * 0.26, uc + Vector2(cos(a1), sin(a1)) * h * 0.26]), ucol)
			var bc := Vector2(c.x + w * 0.20, c.y - h * 0.02 - absf(sin(t * 4.0)) * h * 0.14)
			canvas.draw_circle(bc, h * 0.15, Color.WHITE)
			canvas.draw_arc(bc, h * 0.11, 0.0, PI, 12, UiTheme.CORAL, 5.0, true)
			canvas.draw_arc(bc, h * 0.11, PI, TAU, 12, UiTheme.AQUA, 5.0, true)
			canvas.draw_arc(bc, h * 0.15, 0.0, TAU, 20, Color.WHITE, 2.0, true)
		"mushroom_forest":
			# Glowing spotted toadstools + cyan tip-toe tile!
			canvas.draw_rect(Rect2(Vector2(inner.position.x, c.y + h * 0.14), Vector2(inner.size.x, inner.end.y - (c.y + h * 0.14))), Color(0.22, 0.44, 0.36))
			for idx in 2:
				var mc := Vector2(c.x + (-w * 0.18 if idx == 0 else w * 0.16), c.y + (h * 0.02 if idx == 0 else h * 0.08))
				var mr := h * (0.24 if idx == 0 else 0.18)
				var cap_col := Color(0.90, 0.34, 0.56) if idx == 0 else UiTheme.LAVENDER
				canvas.draw_rect(Rect2(mc + Vector2(-mr * 0.26, 0), Vector2(mr * 0.52, mr * 0.95)), Color(0.96, 0.92, 0.84))
				var pts := PackedVector2Array()
				for k in 13:
					var a := PI + PI * float(k) / 12.0
					pts.append(mc + Vector2(cos(a) * mr, sin(a) * mr * 0.85))
				canvas.draw_colored_polygon(pts, cap_col)
				canvas.draw_circle(mc + Vector2(-mr * 0.35, -mr * 0.35), mr * 0.16, Color(1, 1, 1, 0.9))
				canvas.draw_circle(mc + Vector2(mr * 0.28, -mr * 0.42), mr * 0.13, Color(1, 1, 1, 0.9))
			var tc := Vector2(c.x, c.y + h * 0.20)
			UiTheme.draw_story_rect(canvas, Rect2(tc - Vector2(h * 0.16, h * 0.09), Vector2(h * 0.32, h * 0.18)), Color(0.24, 0.94, 0.86), Color.WHITE, 8, 3.0, {"shadow": 4, "border_w": 2})
			draw_sparkle4(canvas, c + Vector2(w * 0.24, -h * 0.22), h * 0.08 * (0.7 + 0.3 * sin(t * 5.0)), Color(0.55, 1.0, 0.94))
		"candy_clouds":
			# Pink frosted donut wheel + glossy gumdrops!
			var dc := Vector2(c.x - w * 0.08, c.y + h * 0.02)
			canvas.draw_circle(dc, h * 0.28, Color(0.94, 0.72, 0.46))
			canvas.draw_circle(dc, h * 0.25, Color(1.0, 0.50, 0.74))
			canvas.draw_circle(dc, h * 0.10, sky_bot)
			for i in 8:
				var a := TAU * float(i) / 8.0 + t * 1.4
				var scol: Color = [GOLD_LIGHT, UiTheme.AQUA, UiTheme.MINT, Color.WHITE][i % 4]
				canvas.draw_circle(dc + Vector2(cos(a), sin(a)) * h * 0.18, h * 0.028, scol)
			for k in 3:
				var gc := Vector2(c.x + w * 0.18 + (k - 1) * h * 0.14, c.y + h * 0.16 - absf(sin(t * 3.5 + k)) * 5.0)
				var gcol: Color = [UiTheme.CORAL, UiTheme.AQUA, UiTheme.MINT][k]
				canvas.draw_circle(gc, h * 0.09, gcol)
				canvas.draw_circle(gc + Vector2(-2, -3), h * 0.03, Color(1, 1, 1, 0.65))
		"snowy_peaks":
			# Alpine snowy slope + glowing Bronze / Silver / Gold Ski Fall Bullseye!
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(inner.position.x, inner.end.y), Vector2(inner.position.x, c.y - h * 0.08),
				Vector2(inner.end.x, c.y + h * 0.22), inner.end
			]), Color(0.94, 0.98, 1.0))
			var rc := Vector2(c.x + w * 0.02, c.y + h * 0.02)
			var pulse := 1.0 + sin(t * 3.5) * 0.04
			canvas.draw_arc(rc, h * 0.30 * pulse, 0.0, TAU, 32, BRONZE_MID, maxf(4.0, h * 0.055), true)
			canvas.draw_arc(rc, h * 0.20 * pulse, 0.0, TAU, 28, SILVER_LIGHT, maxf(3.5, h * 0.050), true)
			canvas.draw_arc(rc, h * 0.10 * pulse, 0.0, TAU, 24, GOLD_LIGHT, maxf(3.5, h * 0.055), true)
			draw_sparkle4(canvas, rc, h * 0.08, Color.WHITE)
		"wizards_tower":
			# 5 stacked glowing jewel-colored Hex-A-Gone decks!
			var deck_cols := [GOLD_MID, UiTheme.MINT, UiTheme.AQUA, UiTheme.LAVENDER, Color(0.90, 0.60, 0.28)]
			for layer in 5:
				var ly := inner.position.y + h * 0.18 + float(layer) * (h * 0.15)
				var bob := sin(t * 3.0 + float(layer) * 0.8) * 2.5
				for hx in 3:
					var hc := Vector2(c.x + (hx - 1) * h * 0.22, ly + bob)
					var pts := PackedVector2Array()
					for i in 6:
						var a := TAU * float(i) / 6.0
						pts.append(hc + Vector2(cos(a) * h * 0.10, sin(a) * h * 0.048))
					var col: Color = deck_cols[layer]
					canvas.draw_colored_polygon(pts, col)
					canvas.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(1, 1, 1, 0.78), 1.6, true)
			draw_sparkle4(canvas, Vector2(c.x + w * 0.30, c.y - h * 0.22), h * 0.09, GOLD_LIGHT)
		"fairy_ballet":
			# Pink & gold petal music-box stage + spinning ribbon bars!
			var sc := Vector2(c.x, c.y + h * 0.10)
			for i in 8:
				var a0 := TAU * float(i) / 8.0
				var a1 := TAU * float(i + 1) / 8.0 - 0.08
				var pcol := Color(1.0, 0.62, 0.82) if i % 2 == 0 else Color(0.84, 0.72, 1.0)
				canvas.draw_colored_polygon(PackedVector2Array([
					sc, sc + Vector2(cos(a0) * h * 0.32, sin(a0) * h * 0.16),
					sc + Vector2(cos(a1) * h * 0.32, sin(a1) * h * 0.16),
				]), pcol)
			# Lower pink bar & upper gold bar!
			var a_lo := t * 2.2
			var a_hi := -t * 1.1
			canvas.draw_line(sc, sc + Vector2(cos(a_lo) * h * 0.34, sin(a_lo) * h * 0.17), Color(1.0, 0.36, 0.68), maxf(4.0, h * 0.045), true)
			canvas.draw_line(sc + Vector2(0, -h * 0.14), sc + Vector2(cos(a_hi) * h * 0.30, -h * 0.14 + sin(a_hi) * h * 0.14), GOLD_LIGHT, maxf(3.5, h * 0.038), true)
			canvas.draw_circle(sc + Vector2(0, -h * 0.07), h * 0.08, GOLD_MID)
			draw_sparkle4(canvas, Vector2(c.x - w * 0.26, c.y - h * 0.22), h * 0.08, Color.WHITE)
		"jungle_forest":
			# Emerald temple steps + rolling mossy boulder + vine!
			canvas.draw_rect(Rect2(Vector2(inner.position.x, c.y + h * 0.12), Vector2(inner.size.x, inner.end.y - (c.y + h * 0.12))), Color(0.24, 0.56, 0.28))
			for k in 3:
				var tw := w * (0.46 - k * 0.10)
				var ty := c.y + h * (0.16 - k * 0.12)
				canvas.draw_rect(Rect2(Vector2(c.x - tw * 0.5, ty), Vector2(tw, h * 0.12)), Color(0.64, 0.62, 0.50).lightened(k * 0.06))
			var bc := Vector2(c.x + w * 0.16, c.y + h * 0.04 + sin(t * 4.0) * 4.0)
			canvas.draw_circle(bc, h * 0.13, Color(0.50, 0.52, 0.44))
			canvas.draw_circle(bc + Vector2(-3, -3), h * 0.05, Color(0.36, 0.68, 0.34))
			canvas.draw_arc(Vector2(c.x - w * 0.06, inner.position.y), h * 0.34, 0.3, PI * 0.72, 16, Color(0.32, 0.74, 0.30), 4.0, true)
		"sky_castle":
			# Rainbow speed bridge + floating radiant Golden Crown!
			var rcols := [UiTheme.CORAL, GOLD_MID, UiTheme.MINT, UiTheme.AQUA, UiTheme.LAVENDER]
			for i in rcols.size():
				canvas.draw_arc(Vector2(c.x, inner.end.y + h * 0.10), h * (0.50 - i * 0.04), PI * 1.15, PI * 1.85, 24, rcols[i], maxf(3.0, h * 0.036), true)
			draw_crown(canvas, Vector2(c.x, c.y - h * 0.04 + sin(t * 3.5) * 4.0), h / 66.0, true)
			draw_sparkle4(canvas, Vector2(c.x - w * 0.24, c.y - h * 0.20), h * 0.08, Color.WHITE)
			draw_sparkle4(canvas, Vector2(c.x + w * 0.24, c.y - h * 0.14), h * 0.07, GOLD_LIGHT)
		_:
			# Whisker Cup Championship showcase!
			for i in 12:
				var a := TAU * float(i) / 12.0 + t * 0.4
				var d := Vector2(cos(a), sin(a))
				canvas.draw_line(c + d * h * 0.16, c + d * h * 0.44, Color(1.0, 0.90, 0.45, 0.25), 5.0, true)
			draw_trophy(canvas, c + Vector2(0, h * 0.05), h / 82.0, GOLD_MID)
			draw_crown(canvas, c + Vector2(0, -h * 0.26 + sin(t * 3.5) * 3.0), h / 110.0, true)


static func _draw_mini_flag(canvas: CanvasItem, c: Vector2, s: float) -> void:
	canvas.draw_line(c + Vector2(-7, -12) * s, c + Vector2(-7, 12) * s, Color.WHITE, maxf(2.0, 2.5 * s), true)
	for k in 3:
		for j in 2:
			var col := Color(0.16, 0.14, 0.24) if (k + j) % 2 == 0 else Color.WHITE
			canvas.draw_rect(Rect2(c + Vector2(-5 + k * 5.0, -12 + j * 5.0) * s, Vector2(5.0, 5.0) * s), col)

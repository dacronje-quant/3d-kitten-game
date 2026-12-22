class_name OutfitShapesBody
extends RefCounted
## Sculpted procedural geometry builders for Neck (13 shapes), Back & Torso
## Clothes (18 shapes), and 4-Paw Fitted Shoes / Boots / Skates (8 shapes),
## including skeleton-skinned torso, neck-drape, and 4-paw garment builders.

const M := OutfitMesh.Mat
const P := OutfitMesh.Pat
const T := OutfitMesh.Trans
const B := KittenBuilder.Bone


static func _basis_y(dir: Vector3) -> Basis:
	var y := dir.normalized() if dir.length_squared() > 1e-10 else Vector3.UP
	var ref := Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


static func _const_radii(n: int, r: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	out.fill(r)
	return out


## Pumpkin Cloak: seven plump ribbed gores ending in a scalloped hem, a warm
## pumpkin-flesh lining, a leafy collar with a stem and a curly vine, and the
## Pumpkin Hat's glowing jack-o'-lantern face on her back.
## `at(s_u, v)` is a point on the plain cloak: s_u -1..1 across her back, v 0
## at the collar to 1 at the hem. `unit` sets the size of the details.
static func pumpkin_cloak(om: OutfitMesh, at: Callable, a: Color, b: Color, unit: float, thick: float) -> void:
	var gores := 7
	var rows := 16
	var cols := gores * 6
	# The plain surface: point, normal and the way down the cloak.
	var frame := func(s_u: float, v: float) -> Array:
		var e := 0.01
		var p: Vector3 = at.call(s_u, v)
		var du: Vector3 = (at.call(s_u + e, v) as Vector3) - (at.call(s_u - e, v) as Vector3)
		var dv: Vector3 = (at.call(s_u, minf(v + e, 1.0)) as Vector3) - (at.call(s_u, maxf(v - e, 0.0)) as Vector3)
		return [p, du.cross(dv).normalized(), dv.normalized()]
	var flip := 1.0 if ((frame.call(0.0, 0.4) as Array)[1] as Vector3).y >= 0.0 else -1.0
	# The ribbed surface: each gore puffs out in the middle and its hem rounds
	# into a lobe, so the seams sit in creases like a real pumpkin's.
	var surf := func(s_u: float, v: float) -> Array:
		var f: Array = frame.call(s_u, v)
		var n: Vector3 = (f[1] as Vector3) * flip
		var bulge := sin(fposmod((s_u + 1.0) * 0.5 * gores, 1.0) * PI)
		var p: Vector3 = (f[0] as Vector3) + n * bulge * unit * (0.07 + 0.12 * v) \
			+ (f[2] as Vector3) * pow(bulge, 0.6) * unit * 0.12 * pow(v, 4.0)
		return [p, n, f[2]]
	var grid: Array = []
	for r_i in rows + 1:
		var row := PackedVector3Array()
		for c_i in cols + 1:
			row.append((surf.call(lerpf(-1.0, 1.0, float(c_i) / cols), float(r_i) / rows) as Array)[0])
		grid.append(row)
	om.set_style(M.VELVET_FELT, P.NONE, 6.0, b)
	om.wing_sheet(grid, a, a, true, thick, 0.86, a.lerp(Color(1.0, 0.86, 0.5), 0.45))
	# Stitched seams down each crease.
	om.set_style(M.CLOTH, P.NONE, 8.0, b)
	for k in range(1, gores):
		var s_u := -1.0 + 2.0 * float(k) / gores
		var pts := PackedVector3Array()
		for r_i in rows + 1:
			var sf: Array = surf.call(s_u, float(r_i) / rows)
			pts.append((sf[0] as Vector3) + (sf[1] as Vector3) * thick * 0.5)
		om.tube_path(pts, _const_radii(pts.size(), unit * 0.02), 5, a.darkened(0.25))
	# The jack-o'-lantern face, matching the Pumpkin Hat (head end is "up"):
	# dark carved sockets with the candle-glow shapes inside, so it reads on
	# any colour of cloak.
	var face_xf := func(s_u: float, v: float, lift: float) -> Transform3D:
		var sf: Array = surf.call(s_u, v)
		var n: Vector3 = sf[1]
		var up := -(sf[2] as Vector3)
		var x := up.cross(n).normalized()
		return Transform3D(Basis(x, n.cross(x), n), (sf[0] as Vector3) + n * (thick * 0.5 + lift))
	# One continuous grin: a dark carved groove with the glow inside it.
	var grin := func(lift: float) -> PackedVector3Array:
		var pts := PackedVector3Array()
		for k in 9:
			var t := lerpf(-1.0, 1.0, float(k) / 8.0)
			pts.append(face_xf.call(t * 0.30, 0.42 + 0.08 * (1.0 - t * t), lift).origin)
		return pts
	var carved := a.darkened(0.62)
	var glow := Color(1.0, 0.86, 0.22)
	om.set_style(M.CLOTH, P.NONE, 6.0, carved)
	for sx: float in [-1.0, 1.0]:
		om.star3d(face_xf.call(sx * 0.24, 0.26, unit * 0.04), unit * 0.30, unit * 0.16, unit * 0.04, 4, carved)
	om.tube_path(grin.call(unit * 0.03), _const_radii(9, unit * 0.085), 6, carved)
	om.set_style(M.GEM_PEARL, P.NONE, 6.0, glow, 1.15)
	for sx: float in [-1.0, 1.0]:
		om.star3d(face_xf.call(sx * 0.24, 0.26, unit * 0.075), unit * 0.19, unit * 0.09, unit * 0.04, 4, glow)
	om.tube_path(grin.call(unit * 0.07), _const_radii(9, unit * 0.045), 6, glow)
	# Leafy collar across her shoulders, a stem and a curly vine.
	om.set_style(M.CLOTH, P.STITCHING, 7.0, b.lightened(0.25))
	for k in 6:
		var s_u := lerpf(-0.82, 0.82, float(k) / 5.0)
		var sf: Array = surf.call(s_u, 0.05)
		var n: Vector3 = sf[1]
		var d: Vector3 = (sf[2] as Vector3).rotated(n, -s_u * 0.5)
		var x := n.cross(d).normalized()
		om.ellipsoid(Transform3D(Basis(x, n, d), (sf[0] as Vector3) + n * (thick + unit * 0.03) + d * unit * 0.22),
			Vector3(unit * 0.17, unit * 0.035, unit * 0.30), b if k % 2 == 0 else b.darkened(0.1), 5, 10)
	var top: Array = surf.call(0.0, 0.0)
	var tn: Vector3 = top[1]
	var td: Vector3 = top[2]
	var tx := td.cross(tn).normalized()
	var base: Vector3 = (top[0] as Vector3) + tn * (thick + unit * 0.05)
	om.set_style(M.CLOTH, P.NONE, 7.0, b)
	om.tube_path(PackedVector3Array([base, base + tn * unit * 0.22 - td * unit * 0.04, base + tn * unit * 0.32 + tx * unit * 0.10]),
		PackedFloat32Array([unit * 0.085, unit * 0.065, unit * 0.045]), 8, b.darkened(0.3))
	var curl := PackedVector3Array()
	for i in 14:
		var ang := float(i) * 0.62
		var r := unit * (0.17 - float(i) * 0.009)
		curl.append(base + tx * (unit * 0.28 + cos(ang) * r) + td * (sin(ang) * r) + tn * unit * 0.04)
	om.tube_path(curl, _const_radii(curl.size(), unit * 0.022), 5, b)


static func _torso_weights(info: Dictionary, z_pos: float) -> Array:
	var L: float = maxf(float(info.get("body_length", 0.25)), 0.05)
	var u := clampf((z_pos + L * 0.5) / L, 0.0, 1.0)
	if u > 0.92:
		var k := clampf((u - 0.92) / 0.16, 0.0, 0.55)
		return [B.CHEST, 1.0 - k, B.NECK, k]
	return KittenBuilder._chain_w(u, [0.2, 0.5, 0.8], [B.HIPS, B.SPINE, B.CHEST])


# ---------------------------------------------------------------------------
# SLOT 4: NECK (13 shapes) — tilted perpendicular to neck_axis, units = Rh
# ---------------------------------------------------------------------------

static func build_neck(om: OutfitMesh, shape: String, a: Color, b: Color, p: Dictionary) -> void:
	var X := Transform3D.IDENTITY
	var rx: float = float(p.neck_rx)
	var rz: float = float(p.neck_rz)
	var gold := Color(1.0, 0.82, 0.28)

	match shape:
		"bow_tie":
			om.set_style(M.LEATHER, P.STITCHING, 7.0, b)
			om.torus(X, 1.0, 0.062, 24, 8, a.darkened(0.18), 0.0, TAU, Vector3(rx, 1.15, rz))
			var bow_c := Vector3(0.0, 0.025, rz + 0.11)
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			for sx: float in [-1.0, 1.0]:
				var w_grid: Array = []
				for r_i in 7:
					var v := lerpf(-1.0, 1.0, float(r_i) / 6.0)
					var row := PackedVector3Array()
					for c_i in 7:
						var u := float(c_i) / 6.0
						var h_wing := lerpf(0.08, 0.25, u) * (1.0 - 0.12 * u * u)
						var pleat := sin(v * PI * 2.0) * 0.025 * (1.0 - u * 0.5)
						row.append(Vector3(sx * (0.06 + u * 0.44 - 0.065 * u * u * v * v), bow_c.y + v * h_wing, bow_c.z + 0.03 * sin(u * PI) - u * u * 0.08 + pleat))
					w_grid.append(row)
				om.wing_sheet(w_grid, a, a.lightened(0.12), true, 0.036, 0.85)
			om.set_style(M.SATIN_SILK, P.NONE, 8.0, b)
			om.rounded_box(X.translated(bow_c + Vector3(0.0, 0.0, 0.02)), Vector3(0.16, 0.20, 0.12), 0.04, b)

		"bell_collar":
			om.set_style(M.LEATHER, P.STITCHING, 8.0, b)
			om.lathe(X, [Vector2(0.97, -0.095), Vector2(1.03, -0.085), Vector2(1.04, 0.085), Vector2(0.97, 0.095), Vector2(0.95, 0.0), Vector2(0.97, -0.095)], 26, a, {"ellip": Vector2(rx, rz), "u_rep": 3.0})
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.12)
			om.rounded_box(X.translated(Vector3(0.0, 0.0, -rz - 0.03)), Vector3(0.22, 0.22, 0.06), 0.02, gold)
			om.torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, -0.10, rz + 0.06)), 0.075, 0.022, 12, 6, gold)
			var bell_c := Vector3(0.0, -0.26, rz + 0.09)
			om.ellipsoid(X.translated(bell_c), Vector3(0.18, 0.18, 0.18), gold, 10, 16, 0.0, 0.0, 0.86, gold.lightened(0.15))
			om.torus(X.translated(bell_c), 0.185, 0.018, 18, 6, gold.lightened(0.15))
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color(0.12, 0.08, 0.05))
			om.rounded_box(X.translated(bell_c + Vector3(0.0, -0.09, 0.13)), Vector3(0.16, 0.032, 0.08), 0.01, Color(0.10, 0.07, 0.04))

		"rainbow_collar":
			# Kittycorn's: a rainbow all the way round, with pearls on it and three silver bells.
			var silver := Color(0.86, 0.89, 0.97)
			var bits := 42
			for k in bits:
				var t := fposmod(float(k) / bits + 0.25, 1.0)
				var band := KittycornParts.rainbow(1.0 - absf(t * 2.0 - 1.0))
				var a0 := TAU * (k - 0.06) / bits
				var a1 := TAU * (k + 1.06) / bits
				var am := (a0 + a1) * 0.5
				om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, band, 0.08)
				var mid := Vector3(cos(am) * rx, 0.0, sin(am) * rz)
				var out := Vector3(cos(am) * rz, 0.0, sin(am) * rx).normalized()
				var across := out.cross(Vector3.UP)
				om.rounded_box(X * Transform3D(Basis(across, Vector3.UP, out), mid), Vector3(absf(Vector2(cos(a1) * rx - cos(a0) * rx, sin(a1) * rz - sin(a0) * rz).length()), 0.22, 0.09), 0.02, band)
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, Color.WHITE, 0.18)
			for k in 18:
				var ang := TAU * k / 18.0 + 0.087
				var out := Vector3(cos(ang) * rz, 0.0, sin(ang) * rx).normalized()
				om.ellipsoid(X.translated(Vector3(cos(ang) * rx, 0.0, sin(ang) * rz) + out * 0.055), Vector3(0.042, 0.042, 0.042), Color(0.97, 0.9, 1.0), 6, 9)
			om.set_style(M.METAL, P.NONE, 6.0, silver, 0.12)
			om.rounded_box(X.translated(Vector3(0.0, 0.0, -rz - 0.03)), Vector3(0.2, 0.24, 0.06), 0.02, silver)
			for k in 3:
				var ang := PI * 0.5 + (k - 1) * 0.50
				var big := 0.145 if k == 1 else 0.105
				var at := Vector3(cos(ang) * (rx + 0.06), -0.13, sin(ang) * (rz + 0.06))
				om.set_style(M.METAL, P.NONE, 6.0, silver, 0.12)
				om.torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(0.0, 0.02, 0.0)), 0.05, 0.016, 10, 6, silver)
				var bell := at + Vector3(0.0, -0.05 - big, 0.02)
				om.ellipsoid(X.translated(bell), Vector3(big, big, big), silver, 10, 16, 0.0, 0.0, 0.86, Color.WHITE)
				om.torus(X.translated(bell), big * 1.03, 0.014, 16, 6, Color.WHITE)
				om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color(0.16, 0.12, 0.22))
				om.rounded_box(X.translated(bell + Vector3(0.0, -big * 0.5, big * 0.72)), Vector3(big * 0.85, big * 0.18, big * 0.42), 0.008, Color(0.16, 0.12, 0.22))

		"pearls":
			var n_p := 20
			var wire_pts := PackedVector3Array()
			for k in n_p:
				var ang := TAU * float(k) / n_p
				var front := maxf(0.0, sin(ang))
				wire_pts.append(Vector3(cos(ang) * rx, -0.16 * front * front, sin(ang) * rz))
			om.set_style(M.METAL, P.NONE, 6.0, b, 0.1)
			om.tube_path(wire_pts, _const_radii(n_p, 0.018), 6, b, true)
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, Color.WHITE, 0.18)
			for k in n_p:
				var ang := TAU * float(k) / n_p
				var pr := lerpf(0.095, 0.135, maxf(0.0, sin(ang)))
				om.ellipsoid(X.translated(wire_pts[k]), Vector3(pr, pr, pr), a.lightened(0.12), 7, 12, 0.0, 0.0, 0.88)
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.12)
			om.ellipsoid(X.translated(Vector3(0.0, 0.0, -rz)), Vector3(0.09, 0.07, 0.07), gold, 5, 8)

		"ruff":
			om.set_style(M.SATIN_SILK, P.GOLD_TRIM, 7.0, b)
			var r_grid: Array = []
			var segs_r := 54
			for r_i in 5:
				var v := float(r_i) / 4.0
				var row := PackedVector3Array()
				for c_i in segs_r + 1:
					var ang := TAU * float(c_i % segs_r) / segs_r
					var rad_x := rx * (0.94 + v * 0.56)
					var rad_z := rz * (0.94 + v * 0.56)
					row.append(Vector3(cos(ang) * rad_x, sin(ang * 18.0) * (0.04 + 0.18 * v) - 0.06 * v, sin(ang) * rad_z))
				r_grid.append(row)
			om.wing_sheet(r_grid, a, b, true, 0.022, 0.78)

		"lei":
			var n_f := 14
			var cord_pts := PackedVector3Array()
			for k in n_f:
				var ang := TAU * float(k) / n_f
				var front := maxf(0.0, sin(ang))
				cord_pts.append(Vector3(cos(ang) * rx, -0.22 * front * front, sin(ang) * rz))
			om.set_style(M.CLOTH, P.NONE, 8.0, Color(0.24, 0.55, 0.24))
			om.tube_path(cord_pts, _const_radii(n_f, 0.048), 7, Color(0.28, 0.62, 0.28), true)
			var cols := [a, b, a.lightened(0.25), Color(1.0, 0.96, 0.88)]
			for k in n_f:
				var ang := TAU * float(k) / n_f
				var out_d := Vector3(cos(ang), 0.15, sin(ang)).normalized()
				om.petal_flower(Transform3D(_basis_y(out_d), cord_pts[k] + out_d * 0.04), 0.22, 5, cols[k % cols.size()], Color(1.0, 0.88, 0.30), Color(0.30, 0.68, 0.30))

		"scarf":
			om.set_style(M.KNIT, P.PLAID, 5.0, b)
			om.torus(X.translated(Vector3(0.0, 0.08, 0.0)), 0.78, 0.18, 24, 10, a)
			om.torus(X.translated(Vector3(0.0, -0.06, 0.0)), 0.80, 0.17, 24, 10, a)
			om.ribbon_path(PackedVector3Array([Vector3(0.28, -0.05, 0.78), Vector3(0.32, -0.45, 0.86), Vector3(0.34, -0.88, 0.82)]), PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK]), PackedFloat32Array([0.34, 0.36, 0.38]), 0.09, a)
			om.set_style(M.KNIT, P.NONE, 8.0, b)
			for f_i in 5:
				var fx := 0.20 + float(f_i) * 0.07
				om.tube_path(PackedVector3Array([Vector3(fx, -0.88, 0.82), Vector3(fx, -1.04, 0.82)]), PackedFloat32Array([0.024, 0.018]), 5, b)

		"bandana":
			om.set_style(M.CLOTH, P.POLKA_DOTS, 6.0, b)
			om.torus(X, 0.78, 0.10, 22, 8, a)
			var b_grid: Array = []
			for r_i in 6:
				var v := float(r_i) / 5.0
				var row := PackedVector3Array()
				var hw := lerpf(0.62, 0.04, v)
				for c_i in 7:
					var u := lerpf(-1.0, 1.0, float(c_i) / 6.0)
					row.append(Vector3(u * hw, -0.04 - v * 0.78, 0.78 - 0.14 * u * u + 0.06 * v))
				b_grid.append(row)
			om.wing_sheet(b_grid, a, b, true, 0.04, 0.88)

		# --- NEW NECKLACES & COLLARS (6 shapes!) -------------------------
		"heart_locket":
			# Delicate polished metallic chain + plump 3D beveled heart locket with sparkling center gem!
			var ch_pts := PackedVector3Array()
			for k in 24:
				var ang := TAU * float(k) / 24.0
				var front := maxf(0.0, sin(ang))
				ch_pts.append(Vector3(cos(ang) * rx, -0.22 * front * front, sin(ang) * rz))
			om.set_style(M.METAL, P.NONE, 6.0, a.lightened(0.2), 0.12)
			om.tube_path(ch_pts, _const_radii(24, 0.036), 8, a, true)
			var lc := Vector3(0.0, -0.34, rz + 0.05)
			# Sculpted 3D heart locket.
			for sx: float in [-1.0, 1.0]:
				om.ellipsoid(X.translated(lc + Vector3(sx * 0.095, 0.06, 0.0)), Vector3(0.115, 0.12, 0.065), a, 6, 10)
			om.lathe(Transform3D(Basis(Vector3.BACK, PI), lc + Vector3(0.0, 0.05, 0.0)), [Vector2(0.18, 0.0), Vector2(0.10, 0.14), Vector2(0.0, 0.24)], 10, a, {"ellip": Vector2(1.0, 0.36)})
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.32)
			om.gem(Transform3D(_basis_y(Vector3.BACK), lc + Vector3(0.0, 0.02, 0.065)), 0.095, 0.05, 6, Color(0.96, 0.22, 0.45) if a.g > 0.6 else b)

		"star_pendant":
			# Sleek velvet/satin choker with gleaming glowing 3D star medallion + side metallic beads!
			om.set_style(M.VELVET_FELT, P.GOLD_TRIM, 7.0, b)
			om.torus(X, 1.0, 0.068, 26, 8, a, 0.0, TAU, Vector3(rx, 1.15, rz))
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.42)
			var sc := Vector3(0.0, -0.24, rz + 0.07)
			om.star3d(X.translated(sc), 0.24, 0.105, 0.075, 5, gold)
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.30)
			for sx: float in [-1.0, 1.0]:
				om.ellipsoid(X.translated(Vector3(sx * 0.26, -0.04, rz * 0.96 + 0.04)), Vector3(0.06, 0.06, 0.06), b, 5, 8)

		"gem_necklace":
			# Ornate royal collar chain lined across front with 5 graduated faceted cut gemstones!
			var pts := PackedVector3Array()
			for k in 24:
				var ang := TAU * float(k) / 24.0
				var front := maxf(0.0, sin(ang))
				pts.append(Vector3(cos(ang) * rx, -0.18 * front * front, sin(ang) * rz))
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.12)
			om.tube_path(pts, _const_radii(24, 0.040), 8, gold, true)
			var g_cols := [a, b, Color(0.95, 0.22, 0.45), b, a]
			for k in 5:
				var u := lerpf(-1.0, 1.0, float(k) / 4.0)
				var ang := PI * 0.5 + u * 0.68
				var front := maxf(0.0, sin(ang))
				var gp := Vector3(cos(ang) * (rx + 0.04), -0.22 * front * front - (0.06 if k == 2 else 0.0), sin(ang) * (rz + 0.05))
				var gr := 0.14 if k == 2 else (0.105 if absf(u) < 0.6 else 0.085)
				om.set_style(M.METAL, P.NONE, 6.0, gold, 0.10)
				om.torus(Transform3D(_basis_y(Vector3(cos(ang), 0.0, sin(ang))), gp), gr * 0.98, 0.024, 14, 6, gold)
				om.set_style(M.GEM_PEARL, P.NONE, 6.0, g_cols[k], 0.28)
				om.gem(Transform3D(_basis_y(Vector3(cos(ang), 0.0, sin(ang))), gp + Vector3(cos(ang), 0.0, sin(ang)) * 0.025), gr, 0.06, 6, g_cols[k])

		"bat_collar":
			# Spooky Halloween stitched dark velvet/leather collar with mini sculpted bat-wing charm & glowing orange gem!
			om.set_style(M.LEATHER, P.STITCHING, 8.0, b)
			om.torus(X, 1.0, 0.075, 26, 8, a, 0.0, TAU, Vector3(rx, 1.2, rz))
			var bc := Vector3(0.0, -0.18, rz + 0.07)
			om.set_style(M.LEATHER, P.NONE, 7.0, Color(0.12, 0.10, 0.16))
			for sx: float in [-1.0, 1.0]:
				var bg := [
					PackedVector3Array([bc + Vector3(0.0, 0.05, 0.0), bc + Vector3(sx * 0.34, 0.12, -0.04)]),
					PackedVector3Array([bc + Vector3(0.0, -0.06, 0.0), bc + Vector3(sx * 0.26, -0.08, -0.04)]),
				]
				om.wing_sheet(bg, Color(0.14, 0.12, 0.18), a, true, 0.028, 0.88)
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.85)
			om.gem(Transform3D(_basis_y(Vector3.BACK), bc + Vector3(0.0, 0.0, 0.03)), 0.10, 0.055, 6, b)

		"gold_chain":
			# Chunky interlocking polished heavy gold/silver curb links + shiny paw-medallion pendant!
			# A real chain: oval links long along the chain, overlapping so each
			# threads through the next, alternately lying flat and standing up.
			om.set_style(M.METAL, P.NONE, 6.0, a.lightened(0.2), 0.14)
			var n_links := 24
			for k in n_links:
				var ang := TAU * float(k) / n_links
				var front := maxf(0.0, sin(ang))
				var lp := Vector3(cos(ang) * rx, -0.18 * front * front, sin(ang) * rz)
				var nxt := TAU * float(k + 1) / n_links
				var tang := (Vector3(cos(nxt) * rx, -0.18 * pow(maxf(0.0, sin(nxt)), 2.0), sin(nxt) * rz) - lp).normalized()
				var out := Vector3(cos(ang), 0.0, sin(ang)).slide(tang).normalized()
				var axis := Vector3.UP.slide(tang).normalized() if k % 2 == 0 else out
				om.torus(Transform3D(Basis(tang, axis, tang.cross(axis)), lp), 0.13, 0.036, 14, 6,
					a if k % 2 == 0 else a.darkened(0.06), 0.0, TAU, Vector3(1.4, 1.0, 0.9))
			# Chunky round medallion pendant at chest, hung from a bail ring.
			var mc := Vector3(0.0, -0.34, rz + 0.08)
			om.torus(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.0, -0.20, rz + 0.06)), 0.06, 0.028, 12, 6, a)
			om.ellipsoid(X.translated(mc), Vector3(0.22, 0.22, 0.055), a, 8, 16)
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.30)
			om.star3d(X.translated(mc + Vector3(0.0, 0.0, 0.055)), 0.13, 0.058, 0.035, 5, b)

		"easter_collar":
			# Braided spring pastel ribbon collar adorned with 9 cute painted mini Easter eggs!
			var pts := PackedVector3Array()
			for k in 24:
				var ang := TAU * float(k) / 24.0
				var front := maxf(0.0, sin(ang))
				pts.append(Vector3(cos(ang) * rx, -0.18 * front * front, sin(ang) * rz))
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			om.tube_path(pts, _const_radii(24, 0.048), 8, b, true)
			var e_cols := [a, b, Color(1.0, 0.92, 0.56), Color(0.76, 0.68, 1.0)]
			for k in 9:
				var u := lerpf(-1.0, 1.0, float(k) / 8.0)
				var ang := PI * 0.5 + u * 1.35
				var front := maxf(0.0, sin(ang))
				var ep := Vector3(cos(ang) * (rx + 0.04), -0.22 * front * front - 0.05, sin(ang) * (rz + 0.04))
				om.set_style(M.GLOSS_ENAMEL, P.POLKA_DOTS if k % 2 == 0 else P.STRIPES, 7.0, Color.WHITE)
				om.ellipsoid(Transform3D(Basis(Vector3.BACK, u * 0.35), ep), Vector3(0.095, 0.13, 0.095), e_cols[k % e_cols.size()], 6, 10)

		_:
			om.set_style(M.CLOTH, P.NONE, 6.0, b)
			om.torus(X, rx, 0.10, 20, 8, a)


# ---------------------------------------------------------------------------
# SLOT 5: BACK & CLOTHES (18 shapes) — origin on shoulder-blade top, units = body_ry
# ---------------------------------------------------------------------------

static func build_back(om: OutfitMesh, shape: String, a: Color, b: Color, p: Dictionary) -> void:
	var X := Transform3D.IDENTITY
	var brx: float = float(p.body_rx)
	var gold := Color(1.0, 0.84, 0.32)
	var straps := not bool(p.get("icon", false))
	# Wings she wears are made in three pieces, so that they can move (see WingPair).
	var part := str(p.get("part", ""))
	var sides: Array[float] = [-1.0, 1.0]
	match part:
		"left":
			sides = [-1.0]
		"right":
			sides = [1.0]
		"harness":
			sides = []

	match shape:
		"fairy_wings":
			if part in ["", "harness"]:
				_add_wing_harness(om, brx, a, b, gold, straps)
			# Her own colour all over (only the rainbow ones have two).
			var tip := b if b.s > 0.5 else a.lerp(b, 0.3)
			for sx: float in sides:
				var up_grid: Array = []
				for r_i in 7:
					var v := float(r_i) / 6.0
					var row := PackedVector3Array()
					for c_i in 8:
						var u := float(c_i) / 7.0
						var span := u * 1.65
						var chord := sin(u * PI * 0.90 + 0.15) * (0.68 + 0.25 * u)
						row.append(Vector3(sx * (0.14 + span * 0.84), 0.10 + span * 0.62 + (v - 0.45) * chord, -0.10 - span * 0.56 - (1.0 - v) * 0.12 - sin(u * PI) * 0.12))
					up_grid.append(row)
				om.set_style(T.FAIRY_WING, P.NONE, 5.0, tip, 0.45, 0.0, true)
				om.wing_sheet(up_grid, a, tip, false, 0.0, 0.95)
				om.set_style(M.METAL, P.NONE, 6.0, b, 0.25)
				om.tube_path(up_grid[6] as PackedVector3Array, PackedFloat32Array([0.036, 0.032, 0.028, 0.025, 0.022, 0.018, 0.014, 0.012]), 6, b.lightened(0.2))
				var lo_grid: Array = []
				for r_i in 6:
					var v := float(r_i) / 5.0
					var row := PackedVector3Array()
					for c_i in 7:
						var u := float(c_i) / 6.0
						var span := u * 1.15
						var chord := sin(u * PI * 0.92 + 0.12) * 0.56
						row.append(Vector3(sx * (0.14 + span * 0.72), -0.02 - span * 0.18 + (v - 0.5) * chord, -0.18 - span * 0.68 - sin(u * PI) * 0.08))
					lo_grid.append(row)
				om.set_style(T.FAIRY_WING, P.NONE, 5.0, a.lightened(0.25), 0.35, 0.0, true)
				om.wing_sheet(lo_grid, tip, a.lightened(0.15), false, 0.0, 0.95)
				om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.22)
				om.tube_path(lo_grid[0], _const_radii(7, 0.018), 5, b)
				for index in range(3, 7):
					var radius := 0.048 - 0.005 * (index - 3)
					om.ellipsoid(X.translated(up_grid[5][index]), Vector3.ONE * radius, b, 4, 6)

		"butterfly_wings":
			if part in ["", "harness"]:
				_add_wing_harness(om, brx, a.darkened(0.45), b, gold, straps)
			var dark_edge := a.darkened(0.65)
			for sx: float in sides:
				var fg: Array = []
				for r_i in 7:
					var v := float(r_i) / 6.0
					var row := PackedVector3Array()
					for c_i in 8:
						var u := float(c_i) / 7.0
						var span := u * 1.75
						var chord := sin(u * PI * 0.88 + 0.18) * (0.82 + 0.25 * u)
						row.append(Vector3(sx * (0.12 + span * 0.86), 0.12 + span * 0.54 + (v - 0.42) * chord, -0.08 - span * 0.48 - sin(u * PI) * 0.14))
					fg.append(row)
				om.set_style(T.FAIRY_WING, P.NONE, 5.0, b, 0.30, 0.0, true)
				om.wing_sheet(fg, a, b, false, 0.0, 0.95)
				om.set_style(M.VELVET_FELT, P.NONE, 7.0, dark_edge)
				om.tube_path(fg[6] as PackedVector3Array, _const_radii(8, 0.045), 6, dark_edge)
				om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.35)
				om.ellipsoid(Transform3D(Basis.IDENTITY, (fg[4] as PackedVector3Array)[5] + Vector3(0.0, 0.0, 0.02)), Vector3(0.14, 0.14, 0.04), b, 5, 10)
				var hg: Array = []
				for r_i in 6:
					var v := float(r_i) / 5.0
					var row := PackedVector3Array()
					for c_i in 7:
						var u := float(c_i) / 6.0
						var span := u * 1.25
						var chord := sin(u * PI * 0.92 + 0.14) * 0.72
						row.append(Vector3(sx * (0.12 + span * 0.74), -0.04 - span * 0.16 + (v - 0.5) * chord, -0.20 - span * 0.64))
					hg.append(row)
				om.set_style(T.FAIRY_WING, P.NONE, 5.0, a, 0.22, 0.0, true)
				om.wing_sheet(hg, b, a, false, 0.0, 0.95)
				om.set_style(M.VELVET_FELT, P.NONE, 7.0, dark_edge)
				om.tube_path(hg[0] as PackedVector3Array, _const_radii(7, 0.040), 6, dark_edge)

		"angel_wings":
			if part in ["", "harness"]:
				_add_wing_harness(om, brx, a, b, gold, straps)
			om.set_style(M.FEATHER_HORN, P.NONE, 7.0, b.lightened(0.2), 0.06)
			for sx: float in sides:
				var tiers := [
					{"n": 6, "len": 1.38, "w": 0.22, "y0": 0.14, "z0": -0.14, "col": a.lightened(0.12)},
					{"n": 5, "len": 1.02, "w": 0.20, "y0": 0.18, "z0": -0.08, "col": a},
					{"n": 4, "len": 0.68, "w": 0.18, "y0": 0.22, "z0": -0.03, "col": a.lerp(b, 0.35)},
				]
				for tier in tiers:
					var nf: int = int(tier.n)
					for k in nf:
						var frac := float(k) / maxf(float(nf - 1), 1.0)
						var flen: float = float(tier.len) * lerpf(1.0, 0.62, frac)
						var fw: float = float(tier.w)
						var root := Vector3(sx * (0.14 + frac * 0.24), float(tier.y0) + (1.0 - frac) * 0.20, float(tier.z0) - frac * 0.22)
						var dir := Vector3(sx * lerpf(0.90, 0.62, frac), lerpf(0.50, -0.32, frac), lerpf(-0.45, -0.78, frac)).normalized()
						var up_f := Vector3.UP.cross(dir)
						up_f = up_f.normalized() if up_f.length_squared() > 1e-6 else Vector3.RIGHT
						var f_grid: Array = []
						for r_i in 5:
							var rv := float(r_i) / 4.0
							var row := PackedVector3Array()
							var mid := root + dir * (flen * rv) + Vector3(0.0, sin(rv * PI) * 0.12, -rv * rv * 0.14)
							var hw := fw * sin(rv * PI * 0.88 + 0.18)
							for c_i in 5:
								var cu := lerpf(-1.0, 1.0, float(c_i) / 4.0)
								row.append(mid + up_f * (cu * hw) + Vector3(0.0, 0.03 * (1.0 - cu * cu), 0.0))
							f_grid.append(row)
						om.wing_sheet(f_grid, tier.col as Color, (tier.col as Color).lightened(0.12), true, 0.025, 0.84)

		"bat_wings", "dragon_wings":
			var is_drg := shape == "dragon_wings"
			if part in ["", "harness"]:
				_add_wing_harness(om, brx, a, b, gold if is_drg else a.lightened(0.15), straps)
			for sx: float in sides:
				var sh := Vector3(sx * 0.16, 0.08, -0.08)
				var elbow := Vector3(sx * 0.78, 0.48, -0.18)
				var wrist := Vector3(sx * (1.32 if is_drg else 1.18), 0.86 if is_drg else 0.76, -0.26)
				var tips := [
					Vector3(sx * (2.05 if is_drg else 1.82), 0.94 if is_drg else 0.78, -0.48),
					Vector3(sx * (1.82 if is_drg else 1.62), 0.28 if is_drg else 0.22, -0.52),
					Vector3(sx * (1.28 if is_drg else 1.16), -0.14, -0.46),
					Vector3(sx * 0.58, -0.18, -0.36),
				]
				om.set_style(M.LEATHER, P.NONE, 7.0, a.darkened(0.15))
				om.tube_path(PackedVector3Array([sh, elbow, wrist]), PackedFloat32Array([0.082 if is_drg else 0.072, 0.062, 0.052]), 8, a.darkened(0.18))
				om.set_style(M.METAL if is_drg else M.FEATHER_HORN, P.NONE, 6.0, gold if is_drg else Color(0.95, 0.92, 0.82))
				om.tube_path(PackedVector3Array([wrist, wrist + Vector3(sx * 0.08, 0.26 if is_drg else 0.18, 0.12)]), PackedFloat32Array([0.044, 0.008]), 6, gold if is_drg else Color(0.95, 0.92, 0.82))
				for f_i in tips.size():
					var t_pt: Vector3 = tips[f_i]
					om.set_style(M.LEATHER, P.NONE, 7.0, a.darkened(0.22))
					om.tube_path(PackedVector3Array([wrist, wrist.lerp(t_pt, 0.5) + Vector3(0.0, 0.06, 0.05), t_pt]), PackedFloat32Array([0.040, 0.028, 0.016]), 6, a.darkened(0.22))
					if f_i < tips.size() - 1:
						var next_t: Vector3 = tips[f_i + 1]
						var m_grid: Array = []
						for r_i in 5:
							var v := float(r_i) / 4.0
							var row := PackedVector3Array()
							for c_i in 6:
								var u := float(c_i) / 5.0
								var pt := wrist.lerp(t_pt, v).lerp(wrist.lerp(next_t, v), u)
								pt = pt.lerp(wrist, sin(u * PI) * 0.22 * v * v) + Vector3(0.0, 0.04 * sin(u * PI) * sin(v * PI), 0.04 * sin(v * PI))
								row.append(pt)
							m_grid.append(row)
						om.set_style(M.FEATHER_HORN if is_drg else M.LEATHER, P.HEX_SCUTE if is_drg else P.NONE, 6.0, b, 0.08 if is_drg else 0.0)
						om.wing_sheet(m_grid, a, b, true, 0.022, 0.82, a.darkened(0.18))

		"backpack":
			# A cat wears her backpack lying FLAT along her back (not standing up like a
			# person's): the pack's back panel rests on her spine, its zippered front pocket
			# faces the sky, the lid and carry handle sit at the head end, side pockets hang
			# down her flanks and the straps loop round her chest. The whole pack tips a
			# little so its tail end follows the dip of her back behind the shoulders.
			var tilt := Transform3D(Basis(Vector3.RIGHT, -0.07), Vector3(0.0, -0.04, 0.0))
			var pk := func(pos: Vector3) -> Transform3D:
				return tilt * Transform3D(Basis.IDENTITY, pos)
			var strap := b.darkened(0.18)
			# Main pack, a long low cushion lying along her spine.
			om.set_style(M.CLOTH, P.STITCHING, 6.0, b)
			om.rounded_box(pk.call(Vector3(0.0, 0.17, -0.80)), Vector3(1.08, 0.42, 1.50), 0.18, a, 2)
			# Rounded lid capping the head end, with its flap folded over the top.
			om.set_style(M.CLOTH, P.STITCHING, 6.0, b)
			om.ellipsoid(pk.call(Vector3(0.0, 0.19, -0.06)), Vector3(0.54, 0.22, 0.13), a.darkened(0.06), 7, 14)
			om.rounded_box(pk.call(Vector3(0.0, 0.39, -0.18)), Vector3(1.06, 0.08, 0.34), 0.035, a.darkened(0.06), 2)
			# Front pocket, now on top facing the sky.
			om.set_style(M.CLOTH, P.STITCHING, 7.0, a)
			om.rounded_box(pk.call(Vector3(0.0, 0.42, -0.92)), Vector3(0.80, 0.14, 0.78), 0.06, b, 2)
			# Two lid straps with gold buckles running back onto the pocket.
			om.set_style(M.LEATHER, P.STITCHING, 7.0, strap.lightened(0.3))
			for sx: float in [-1.0, 1.0]:
				om.rounded_box(pk.call(Vector3(sx * 0.24, 0.435, -0.42)), Vector3(0.10, 0.03, 0.36), 0.012, strap)
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.10)
			for sx: float in [-1.0, 1.0]:
				om.rounded_box(pk.call(Vector3(sx * 0.24, 0.46, -0.56)), Vector3(0.14, 0.035, 0.08), 0.01, gold)
			# Zipper across the pocket (with its pull tab lying flat) and a star badge.
			var z0: Vector3 = tilt * Vector3(-0.34, 0.495, -1.22)
			var z1: Vector3 = tilt * Vector3(0.34, 0.495, -1.22)
			om.tube_path(PackedVector3Array([z0, z1]), PackedFloat32Array([0.02, 0.02]), 6, gold)
			om.rounded_box(pk.call(Vector3(0.18, 0.505, -1.27)), Vector3(0.06, 0.025, 0.12), 0.01, gold)
			om.star3d(tilt * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.50, -0.90)), 0.14, 0.06, 0.04, 5, gold)
			# Carry handle arching up off the lid.
			om.set_style(M.LEATHER, P.NONE, 7.0, b)
			om.torus(tilt * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.42, -0.14)), 0.18, 0.035, 16, 8, strap, 0.0, PI)
			# Puffy side bottle pockets hanging down her flanks.
			om.set_style(M.CLOTH, P.NONE, 7.0, b)
			for sx: float in [-1.0, 1.0]:
				om.rounded_box(tilt * Transform3D(Basis(Vector3.BACK, sx * 0.22), Vector3(sx * 0.54, 0.12, -0.90)), Vector3(0.16, 0.30, 0.56), 0.075, b.darkened(0.06))
			# Padded straps looping forward round her chest to a front buckle.
			if straps:
				_add_chest_straps(om, brx, strap, gold)

		"jetpack":
			# Retro twin rocket jetpack, worn the cat way like the backpack: the two
			# rockets lie FLAT along her back on either side of her spine, noses toward
			# her head and exhaust bells (with their glowing flames) toward her tail.
			var jtilt := Transform3D(Basis(Vector3.RIGHT, -0.07), Vector3(0.0, -0.04, 0.0))
			# Harness plate along her spine, under the rockets.
			om.set_style(M.METAL, P.NONE, 6.0, Color(0.75, 0.78, 0.84))
			om.rounded_box(jtilt * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.10, -0.52)), Vector3(0.78, 0.20, 0.80), 0.06, Color(0.52, 0.56, 0.64))
			# Pressure gauge dial facing the sky, in the valley between the rockets.
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color.WHITE)
			om.ellipsoid(jtilt * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.28, -0.50)), Vector3(0.11, 0.04, 0.11), Color(0.95, 0.98, 1.0), 6, 12)
			for sx: float in [-1.0, 1.0]:
				# Each rocket's own +Y (base to nose) points along her back toward her head.
				var tc := Vector3(sx * 0.32, 0.22, -1.08)
				var t_xf := jtilt * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), tc)
				# Glossy rocket tank body + ogive nose cone.
				om.set_style(M.GLOSS_ENAMEL, P.STRIPES, 4.0, b)
				var tank_prof := [
					Vector2(0.24, 0.0), Vector2(0.26, 0.10), Vector2(0.26, 0.72),
					Vector2(0.20, 0.94), Vector2(0.09, 1.08), Vector2(0.0, 1.14),
				]
				om.lathe(t_xf, tank_prof, 18, a, {"cap_bottom": true, "top_col": b})
				# Polished metallic tank clamp bands.
				om.set_style(M.METAL, P.NONE, 6.0, gold, 0.08)
				om.torus(t_xf.translated_local(Vector3(0.0, 0.22, 0.0)), 0.268, 0.030, 18, 6, gold)
				om.torus(t_xf.translated_local(Vector3(0.0, 0.62, 0.0)), 0.268, 0.030, 18, 6, gold)
				# Stabilizer side fin.
				om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b)
				var fin_g := [
					PackedVector3Array([t_xf * Vector3(sx * 0.24, 0.12, 0.0), t_xf * Vector3(sx * 0.48, 0.02, -0.06)]),
					PackedVector3Array([t_xf * Vector3(sx * 0.24, 0.46, 0.0), t_xf * Vector3(sx * 0.42, 0.16, -0.04)]),
				]
				om.wing_sheet(fin_g, b, b.darkened(0.1), true, 0.038, 0.9)
				# Beveled metallic exhaust nozzle bell.
				om.set_style(M.METAL, P.NONE, 6.0, Color(0.32, 0.34, 0.40))
				om.lathe(t_xf, [Vector2(0.20, -0.22), Vector2(0.13, -0.02)], 14, Color(0.32, 0.34, 0.40), {"cap_bottom": true})
				# Glowing translucent plasma thruster flame cone!
				om.set_style(T.HALO_AURA, P.NONE, 4.0, Color(1.0, 0.95, 0.55), 1.4, 0.0, true)
				om.lathe(t_xf, [Vector2(0.02, -0.58), Vector2(0.14, -0.32), Vector2(0.16, -0.20)], 12, Color(1.0, 0.55, 0.18))
			if straps:
				_add_chest_straps(om, brx, Color(0.28, 0.24, 0.24), gold)

		# --- NEW BACK ITEMS (5 rigid + 3 skinned previews) ---------------
		"easter_basket":
			# Woven straw Easter egg basket perched on the back, overflowing with painted pastel Easter eggs!
			var straw := Color(0.90, 0.76, 0.46)
			om.set_style(M.STRAW, P.NONE, 7.0, straw.darkened(0.18))
			var bc := Vector3(0.0, -0.05, -0.52)
			om.lathe(X.translated(bc), [Vector2(0.48, 0.0), Vector2(0.62, 0.28), Vector2(0.68, 0.56), Vector2(0.58, 0.56), Vector2(0.44, 0.08)], 22, straw, {"ellip": Vector2(1.0, 1.15), "cap_bottom": true, "u_rep": 3.0})
			om.torus(X.translated(bc + Vector3(0.0, 0.55, 0.0)), 0.65, 0.065, 22, 8, straw.lightened(0.06), 0.0, TAU, Vector3(1.0, 1.0, 1.15))
			# Arched braided basket handle.
			om.torus(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), bc + Vector3(0.0, 0.56, 0.0)), 0.62, 0.055, 22, 8, straw, 0.0, PI)
			# Shredded pastel green grass bed + 5 colorful speckled Easter eggs!
			om.set_style(M.PLUSH_FUR, P.NONE, 9.0, Color(0.52, 0.88, 0.54))
			om.ellipsoid(X.translated(bc + Vector3(0.0, 0.48, 0.0)), Vector3(0.54, 0.14, 0.60), Color(0.52, 0.88, 0.54), 5, 12, 0.14, 4.1)
			var e_cols := [a, b, Color(1.0, 0.92, 0.54), Color(0.76, 0.68, 1.0), Color(0.62, 0.88, 1.0)]
			var e_offs := [Vector3(0.0, 0.62, 0.0), Vector3(-0.24, 0.58, 0.20), Vector3(0.24, 0.58, 0.18), Vector3(-0.22, 0.58, -0.22), Vector3(0.22, 0.58, -0.20)]
			for k in 5:
				om.set_style(M.GLOSS_ENAMEL, P.POLKA_DOTS if k % 2 == 0 else P.STRIPES, 7.0, Color.WHITE)
				om.ellipsoid(Transform3D(Basis(Vector3.BACK, (k - 2) * 0.14), bc + e_offs[k]), Vector3(0.15, 0.21, 0.15), e_cols[k], 6, 10)
			if straps:
				_add_chest_straps(om, brx, a, gold)

		"rainbow_cloud":
			# Billowy fluffy white plush cloud + vibrant 5-band 3D glossy pastel rainbow arching behind!
			var cc := Vector3(0.0, 0.22, -0.44)
			om.set_style(M.PLUSH_FUR, P.NONE, 8.0, Color.WHITE)
			for off in [Vector3(0.0, 0.12, 0.0), Vector3(-0.46, 0.0, 0.04), Vector3(0.46, 0.0, 0.04), Vector3(-0.24, 0.18, -0.14), Vector3(0.24, 0.18, -0.14), Vector3(0.0, 0.04, 0.22)]:
				om.ellipsoid(X.translated(cc + (off as Vector3)), Vector3(0.36, 0.28, 0.32), Color(0.98, 0.99, 1.0), 7, 12, 0.10, (off as Vector3).x * 3.0)
			var rb_cols := [Color(1.0, 0.42, 0.52), Color(1.0, 0.80, 0.30), Color(0.44, 0.88, 0.60), Color(0.42, 0.74, 1.0), Color(0.76, 0.54, 1.0)]
			# The two smaller cloud banks anchor the coloured ribbons.
			for side: float in [-1.0, 1.0]:
				om.ellipsoid(X.translated(cc + Vector3(side * 0.89, 0.18, -0.13)), Vector3(0.36, 0.18, 0.25), b.lightened(0.62), 7, 12, 0.11, side)
			var rb_xf := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 - 0.18), cc + Vector3(0.0, 0.18, -0.14))
			for k in 5:
				om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, rb_cols[k], 0.16)
				om.torus(rb_xf, 1.18 - float(k) * 0.13, 0.068, 28, 8, rb_cols[k], 0.06, PI - 0.06)
			_add_wing_harness(om, brx, Color(0.96, 0.98, 1.0), b, gold, straps)

		"guitar":
			# Cute miniature acoustic/star guitar slung diagonally across the back!
			var g_xf := Transform3D(Basis(Vector3.BACK, -0.94) * Basis(Vector3.RIGHT, -0.42), Vector3(-0.21, 0.40, -0.44))
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b)
			# Figure-8 acoustic guitar body.
			om.ellipsoid(g_xf.translated_local(Vector3(0.0, -0.26, 0.0)), Vector3(0.48, 0.44, 0.16), a, 8, 16)
			om.ellipsoid(g_xf.translated_local(Vector3(0.0, 0.20, 0.0)), Vector3(0.36, 0.34, 0.15), a, 7, 14)
			# Sound hole & cream bridge.
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color(0.12, 0.08, 0.08))
			om.ellipsoid(g_xf.translated_local(Vector3(0.0, 0.08, -0.14)), Vector3(0.16, 0.16, 0.04), Color(0.12, 0.08, 0.08), 5, 12)
			om.set_style(M.METAL, P.NONE, 6.0, gold)
			om.torus(g_xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.08, -0.16)), 0.17, 0.022, 16, 6, gold)
			om.rounded_box(g_xf.translated_local(Vector3(0.0, -0.24, -0.16)), Vector3(0.28, 0.08, 0.04), 0.015, b)
			# Fretboard neck, headstock & metallic tuning pegs!
			om.set_style(M.LEATHER, P.NONE, 7.0, Color(0.30, 0.18, 0.12))
			om.rounded_box(g_xf.translated_local(Vector3(0.0, 0.88, -0.02)), Vector3(0.15, 0.96, 0.09), 0.02, Color(0.28, 0.18, 0.12))
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b)
			om.rounded_box(g_xf.translated_local(Vector3(0.0, 1.44, -0.02)), Vector3(0.22, 0.28, 0.09), 0.03, a)
			om.set_style(M.METAL, P.NONE, 6.0, gold)
			for sx: float in [-1.0, 1.0]:
				for pk in 2:
					om.ellipsoid(g_xf.translated_local(Vector3(sx * 0.14, 1.38 + float(pk) * 0.11, -0.02)), Vector3(0.045, 0.035, 0.035), gold, 4, 6)
			# Taut strings run from the bridge over the sound hole to the nut.
			for string in 4:
				var x := (string - 1.5) * 0.031
				var cord := PackedVector3Array([g_xf * Vector3(x, -0.24, -0.19),
					g_xf * Vector3(x, 0.08, -0.20), g_xf * Vector3(x, 0.46, -0.13),
					g_xf * Vector3(x, 1.34, -0.075)])
				om.tube_path(cord, _const_radii(4, 0.006), 4, b)
			for fret in 6:
				om.rounded_box(g_xf.translated_local(Vector3(0.0, 0.60 + 0.12 * fret, -0.068)), Vector3(0.145, 0.017, 0.012), 0.003, gold, 1)
			if straps:
				_add_chest_straps(om, brx, Color(0.24, 0.18, 0.16), gold)

		"shark_fin":
			# A plush shark's dorsal fin standing up mid-back: a long base, a convex
			# leading edge sweeping back to a pointed tip, a curved trailing edge,
			# plump at the base and thinning to the tip, with a stitched seam.
			var lead := func(v: float) -> float:
				return 0.40 - 0.98 * pow(v, 1.7)
			var trail := func(v: float) -> float:
				return -0.68 + 0.10 * v + 0.16 * sin(v * PI)
			var fin_pt := func(v: float, u: float, side: float) -> Vector3:
				var half := 0.15 * pow(1.0 - v, 0.8) * pow(sin(u * PI), 0.6)
				return Vector3(side * half, -0.04 + v * 1.15, lerpf(lead.call(v), trail.call(v), u))
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, b)
			for side: float in [1.0, -1.0]:
				var g: Array = []
				for r_i in 13:
					var row := PackedVector3Array()
					for c_i in 11:
						# Columns run the other way on the left side, so both faces point out.
						var u := float(c_i) / 10.0 if side > 0.0 else 1.0 - float(c_i) / 10.0
						row.append(fin_pt.call(float(r_i) / 12.0, u, side))
					g.append(row)
				om.wing_sheet(g, a, a.lightened(0.12), false, 0.0, 0.82)
			# Soft seam along the leading edge, in the light colour.
			om.set_style(M.CLOTH, P.NONE, 8.0, b)
			var seam := PackedVector3Array()
			for r_i in 12:
				seam.append(fin_pt.call(float(r_i) / 12.0, 0.0, 0.0) + Vector3(0.0, 0.0, 0.012))
			om.tube_path(seam, _const_radii(seam.size(), 0.022), 5, b)
			# A low plush pad where the fin sits on her back.
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, b)
			om.ellipsoid(X.translated(Vector3(0.0, -0.05, -0.14)), Vector3(0.22, 0.06, 0.62), a.darkened(0.06), 5, 12)
			if straps:
				_add_chest_straps(om, brx, a.darkened(0.12), b)

		"pumpkin_cape":
			# Stand-alone (reward pop): the cloak draped over an imaginary back.
			var at := func(s_u: float, v: float) -> Vector3:
				var hw := lerpf(0.45, 0.95, v)
				return Vector3(s_u * hw, 0.25 - v * 0.85, 0.45 - v * 1.35 - 0.18 * s_u * s_u)
			pumpkin_cloak(om, at, a, b, 0.5, 0.036)

		"cape":
			om.set_style(M.VELVET_FELT, P.GOLD_TRIM, 6.0, gold)
			var c_grid: Array = []
			for r_i in 8:
				var v := float(r_i) / 7.0
				var row := PackedVector3Array()
				var hw := lerpf(0.45, 0.95, v)
				for c_i in 11:
					var u := lerpf(-1.0, 1.0, float(c_i) / 10.0)
					row.append(Vector3(u * hw, 0.25 - v * 0.85 + sin(u * PI * 3.0) * 0.06 * v, 0.45 - v * 1.35 - 0.18 * u * u))
				c_grid.append(row)
			om.wing_sheet(c_grid, a, gold, true, 0.036, 0.88, b)
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.12)
			om.gem(X.translated(Vector3(0.0, 0.26, 0.48)), 0.14, 0.08, 6, b)

		"tutu":
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			om.torus(X, 0.75, 0.11, 24, 8, b)
			for tier in 3:
				var t_col: Color = [a, b, a.lightened(0.22)][tier]
				om.set_style(T.TULLE, P.NONE, 5.0, b, 0.0, 0.0, true)
				var g: Array = []
				var segs_t := 36
				for r_i in 4:
					var v := float(r_i) / 3.0
					var row := PackedVector3Array()
					for c_i in segs_t + 1:
						var ang := TAU * float(c_i % segs_t) / segs_t
						var rr := lerpf(0.76, 1.32 - float(tier) * 0.12, v)
						row.append(Vector3(cos(ang) * rr, -0.05 + float(tier) * 0.09 - v * 0.18 + sin(ang * 14.0 + float(tier) * 1.5) * 0.10 * v, sin(ang) * rr))
					g.append(row)
				om.wing_sheet(g, t_col, b, false, 0.0, 0.92)

		"shell":
			om.set_style(M.FEATHER_HORN, P.HEX_SCUTE, 5.0, b)
			om.lathe(X, [Vector2(0.95, -0.15), Vector2(0.98, 0.02), Vector2(0.84, 0.36), Vector2(0.48, 0.56), Vector2(0.0, 0.62)], 20, a, {"ellip": Vector2(0.95, 1.25), "cap_bottom": true})
			om.set_style(M.FEATHER_HORN, P.NONE, 6.0, b)
			om.torus(X.translated(Vector3(0.0, -0.10, 0.0)), 0.98, 0.10, 22, 8, b, 0.0, TAU, Vector3(0.96, 1.0, 1.26))

		"sweater", "hoodie", "sundress":
			om.set_style(M.KNIT if shape == "sweater" else (M.SATIN_SILK if shape == "sundress" else M.CLOTH), P.STRIPES if shape == "sweater" else P.POLKA_DOTS, 6.0, b)
			var bot_r := 0.96 if shape == "sundress" else 0.68
			om.lathe(X, [Vector2(bot_r, -0.65), Vector2(0.72, 0.0), Vector2(0.64, 0.55), Vector2(0.48, 0.72)], 22, a, {"ellip": Vector2(1.0, 0.88), "cap_bottom": true, "cap_top": true})
			om.set_style(M.SATIN_SILK if shape == "sundress" else M.KNIT, P.NONE, 8.0, b)
			om.torus(X.translated(Vector3(0.0, 0.70, 0.0)), 0.48, 0.11, 20, 8, b, 0.0, TAU, Vector3(1.0, 1.1, 0.88))
			if shape == "hoodie":
				om.ellipsoid(X.translated(Vector3(0.0, 0.76, -0.34)), Vector3(0.44, 0.24, 0.34), a.darkened(0.06), 6, 12)

		_:
			om.set_style(M.CLOTH, P.NONE, 6.0, b)
			om.ellipsoid(X, Vector3(0.5, 0.5, 0.5), a)


static func _add_wing_harness(om: OutfitMesh, brx: float, a: Color, b: Color, gold: Color, straps := true) -> void:
	om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
	om.rounded_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.04, -0.08)), Vector3(0.46, 0.14, 0.36), 0.05, a)
	om.set_style(M.METAL, P.NONE, 6.0, gold, 0.12)
	om.gem(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.13, -0.08)), 0.11, 0.06, 6, b)
	# Soft ribbon loops curving down round her shoulders (left off in wardrobe pictures).
	if not straps:
		return
	om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
	for sx: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		var nrms := PackedVector3Array()
		for i in 9:
			var ang := lerpf(0.0, PI * 0.72, float(i) / 8.0)
			pts.append(Vector3(sx * (sin(ang) * (brx + 0.06) + (1.0 - sin(ang)) * 0.22), -1.0 + cos(ang) * 1.04, -0.08 + sin(ang) * 0.22))
			nrms.append(Vector3(sx * sin(ang), cos(ang), 0.15).normalized())
		om.ribbon_path(pts, nrms, _const_radii(9, 0.12), 0.025, b)


static func _add_chest_straps(om: OutfitMesh, brx: float, strap_col: Color, gold: Color) -> void:
	om.set_style(M.LEATHER, P.STITCHING, 7.0, strap_col.lightened(0.3))
	for sx: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		var nrms := PackedVector3Array()
		for i in 11:
			var ang := lerpf(0.0, PI * 0.88, float(i) / 10.0)
			pts.append(Vector3(sx * (sin(ang) * (brx + 0.07) + (1.0 - sin(ang)) * 0.32), -0.96 + cos(ang) * 1.04, -0.12 + sin(ang) * 0.42))
			nrms.append(Vector3(sx * sin(ang), cos(ang), 0.25).normalized())
		om.ribbon_path(pts, nrms, _const_radii(11, 0.15), 0.032, strap_col)
	om.set_style(M.METAL, P.NONE, 6.0, gold, 0.08)
	om.rounded_box(Transform3D(Basis.IDENTITY, Vector3(0.0, -1.05, 0.36)), Vector3(0.24, 0.18, 0.08), 0.02, gold)


# ---------------------------------------------------------------------------
# SLOT 6: PAWS / SHOES (8 shapes) — shared sculptor for 4-paw skinned & RewardPop!
# ---------------------------------------------------------------------------

## Standalone RewardPop preview: a cute angled side-by-side pair of shoes!
static func build_paws_preview(om: OutfitMesh, shape: String, a: Color, b: Color) -> void:
	for sx: float in [-1.0, 1.0]:
		var xf := Transform3D(Basis(Vector3.UP, sx * 0.18), Vector3(sx * 0.42, -0.20, 0.0))
		_build_single_shoe(om, shape, a, b, xf, 0.32, 0.24, 0.44, Vector3(0.0, 0.36, -0.18), 0.26, 0.26, 0.56, sx)


## Builds one fitted shoe/boot/skate/slipper in the local frame of `xf_foot`
## (origin at ground directly under paw_center, +Y up, +Z forward toward toes).
static func _build_single_shoe(om: OutfitMesh, shape: String, a: Color, b: Color,
		xf_foot: Transform3D, sx: float, sy: float, sz: float,
		ankle_off: Vector3, ankle_rx: float, ankle_rz: float, boot_h: float, side: float) -> void:
	var gold := Color(1.0, 0.84, 0.32)
	var sole_c := Color(0.97, 0.97, 0.99)
	var dark_sole := Color(0.20, 0.18, 0.22)
	var foot_c := Vector3(0.0, sy * 0.88, sz * 0.08)
	var shaft_c := Vector3(ankle_off.x, 0.0, ankle_off.z * 0.62)

	match shape:
		"sneakers":
			# Chunky white rubber sole + rounded rubber toe cap + stitched canvas upper + laces!
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, sole_c)
			om.lathe(xf_foot.translated_local(Vector3(0.0, 0.0, sz * 0.05)), [
				Vector2(0.98, 0.0), Vector2(1.06, sy * 0.22), Vector2(1.04, sy * 0.44), Vector2(0.95, sy * 0.46),
			], 18, sole_c, {"ellip": Vector2(sx * 1.04, sz * 1.06), "cap_bottom": true})
			om.ellipsoid(xf_foot.translated_local(Vector3(0.0, sy * 0.78, sz * 0.75)), Vector3(sx * 0.79, sy * 0.68, sz * 0.40), sole_c, 9, 16)
			# Stitched canvas sneaker upper & ankle collar.
			om.set_style(M.CLOTH, P.STITCHING, 7.0, b)
			om.ellipsoid(xf_foot.translated_local(foot_c), Vector3(sx * 1.02, sy * 0.92, sz * 1.02), a, 7, 14)
			var cuff_h := minf(boot_h * 0.72, ankle_off.y * 1.15)
			om.lathe(xf_foot.translated_local(shaft_c), [
				Vector2(1.04, sy * 0.45), Vector2(1.02, cuff_h), Vector2(0.92, cuff_h + sy * 0.12),
			], 16, a, {"ellip": Vector2(ankle_rx * 1.06, ankle_rz * 1.06)})
			# Contrast collar rim + 3 crisp white laces across top of foot!
			om.set_style(M.CLOTH, P.NONE, 8.0, b)
			om.torus(xf_foot.translated_local(shaft_c + Vector3(0.0, cuff_h, 0.0)), 1.02, sy * 0.16, 16, 6, b, 0.0, TAU, Vector3(ankle_rx * 1.06, 1.0, ankle_rz * 1.06))
			om.set_style(M.CLOTH, P.NONE, 8.0, sole_c)
			# Follow the upper's ellipsoid from eyelet to eyelet.
			for lk in 3:
				var lace := PackedVector3Array()
				var z := 0.28 + 0.16 * lk
				for step in 7:
					var x := lerpf(-0.46, 0.46, step / 6.0)
					var y := sqrt(1.02 * 1.02 - x * x - (z - 0.08) * (z - 0.08))
					var q := Vector3(x * sx, sy * (0.88 + 0.90 * y), z * sz)
					lace.append(xf_foot * q)
					if step == 0 or step == 6:
						om.ellipsoid(xf_foot.translated_local(q), Vector3.ONE * sy * 0.112, a.darkened(0.4), 4, 6)
				om.tube_path(lace, _const_radii(7, sy * 0.065), 5, sole_c)
			om.torus(xf_foot.translated_local(Vector3(0.0, sy * 0.26, sz * 0.05)), 1.06, sy * 0.043, 24, 5, a.darkened(0.18), 0.0, TAU, Vector3(sx * 1.04, 1.0, sz * 1.06))

		"rain_boots":
			# Glossy waterproof rubber Wellington boot with chunky tread sole, tall shaft, rolled cuff & buckle!
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, dark_sole)
			om.lathe(xf_foot.translated_local(Vector3(0.0, 0.0, sz * 0.06)), [
				Vector2(1.00, 0.0), Vector2(1.08, sy * 0.24), Vector2(1.04, sy * 0.44),
			], 18, b.darkened(0.18), {"ellip": Vector2(sx * 1.06, sz * 1.08), "cap_bottom": true})
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, a)
			om.ellipsoid(xf_foot.translated_local(foot_c), Vector3(sx * 1.05, sy * 0.96, sz * 1.06), a, 7, 14)
			om.lathe(xf_foot.translated_local(shaft_c), [
				Vector2(1.04, sy * 0.42), Vector2(1.02, boot_h * 0.55), Vector2(1.08, boot_h),
			], 18, a, {"ellip": Vector2(ankle_rx * 1.08, ankle_rz * 1.08)})
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b)
			om.torus(xf_foot.translated_local(shaft_c + Vector3(0.0, boot_h, 0.0)), 1.08, sy * 0.22, 18, 7, b, 0.0, TAU, Vector3(ankle_rx * 1.08, 1.0, ankle_rz * 1.08))
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.10)
			om.rounded_box(xf_foot.translated_local(shaft_c + Vector3(side * ankle_rx * 1.15, boot_h * 0.84, 0.0)), Vector3(sy * 0.18, sy * 0.42, sy * 0.48), sy * 0.05, gold)

		"fairy_slippers":
			# Delicate iridescent satin ballet slippers with criss-cross ankle ribbons & sparkling toe gem!
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			om.lathe(xf_foot.translated_local(Vector3(0.0, 0.0, sz * 0.04)), [
				Vector2(0.95, 0.0), Vector2(1.02, sy * 0.20), Vector2(1.00, sy * 0.72), Vector2(0.92, sy * 0.90),
			], 18, a, {"ellip": Vector2(sx * 1.02, sz * 1.04), "cap_bottom": true})
			om.ellipsoid(xf_foot.translated_local(Vector3(0.0, sy * 0.62, sz * 0.54)), Vector3(sx * 0.88, sy * 0.58, sz * 0.56), a, 6, 12)
			# Sparkling faceted toe gem!
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.35)
			om.gem(xf_foot * Transform3D(_basis_y(Vector3(0.0, 0.7, 0.7)), Vector3(0.0, sy * 1.12, sz * 0.62)), sx * 0.34, sy * 0.34, 6, b)
			# Dainty criss-cross satin ankle ribbons!
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			for rk in 2:
				var ry_r := sy * 1.12 + float(rk) * (boot_h * 0.22)
				om.torus(xf_foot * Transform3D(Basis(Vector3.BACK, 0.22 if rk == 0 else -0.22), shaft_c + Vector3(0.0, ry_r, 0.0)), 1.0, sy * 0.14, 20, 6, b, 0.0, TAU, Vector3(ankle_rx * 0.94, 1.0, ankle_rz * 0.94))

		"cowboy_boots":
			# Stitched suede Western boots with stacked heel, scalloped top collar & tiny gold spur!
			om.set_style(M.LEATHER, P.NONE, 7.0, dark_sole)
			om.lathe(xf_foot.translated_local(Vector3(0.0, 0.0, sz * 0.05)), [
				Vector2(0.98, 0.0), Vector2(1.04, sy * 0.28),
			], 16, dark_sole, {"ellip": Vector2(sx * 1.04, sz * 1.12), "cap_bottom": true})
			om.set_style(M.LEATHER, P.STITCHING, 7.0, b)
			om.ellipsoid(xf_foot.translated_local(foot_c + Vector3(0.0, 0.0, sz * 0.08)), Vector3(sx * 1.02, sy * 0.90, sz * 1.14), a, 7, 14)
			om.lathe(xf_foot.translated_local(shaft_c), [
				Vector2(1.04, sy * 0.45), Vector2(1.02, boot_h * 0.55), Vector2(1.12, boot_h),
			], 18, a, {"ellip": Vector2(ankle_rx * 1.08, ankle_rz * 1.08), "wave_amp": sy * 0.24, "wave_freq": 2.0})
			om.set_style(M.LEATHER, P.NONE, 8.0, b)
			om.torus(xf_foot.translated_local(shaft_c + Vector3(0.0, boot_h, 0.0)), 1.12, sy * 0.16, 18, 6, b, 0.0, TAU, Vector3(ankle_rx * 1.08, 1.0, ankle_rz * 1.08))
			# Tiny golden Western spur at back heel!
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.12)
			om.star3d(xf_foot * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.0, sy * 0.45, -sz * 1.05)), sy * 0.36, sy * 0.15, sy * 0.12, 6, gold)
			# A gold star on the outside of each shaft, so they read as cowboy
			# boots from the front too, and a darker toe cap.
			om.star3d(xf_foot * Transform3D(Basis(Vector3.UP, side * PI * 0.5), shaft_c + Vector3(side * ankle_rx * 1.2, boot_h * 0.6, 0.0)),
				boot_h * 0.24, boot_h * 0.1, boot_h * 0.06, 5, gold)
			om.set_style(M.LEATHER, P.STITCHING, 7.0, a)
			om.ellipsoid(xf_foot.translated_local(foot_c + Vector3(0.0, -sy * 0.12, sz * 0.74)), Vector3(sx * 0.66, sy * 0.6, sz * 0.44), b, 6, 10)

		"roller_skates":
			# Retro quad roller skates! Striped boot + metallic undercarriage + 4 colorful wheels + toe stopper!
			var lift := sy * 0.56
			var b_xf := xf_foot.translated_local(Vector3(0.0, lift, 0.0))
			om.set_style(M.GLOSS_ENAMEL, P.STRIPES, 6.0, b)
			om.ellipsoid(b_xf.translated_local(Vector3(0.0, sy * 0.65, sz * 0.06)), Vector3(sx * 1.02, sy * 0.82, sz * 1.04), a, 7, 14)
			var cuff_h := minf(boot_h * 0.85, ankle_off.y * 1.1)
			om.lathe(b_xf.translated_local(shaft_c), [
				Vector2(1.04, sy * 0.25), Vector2(1.04, cuff_h),
			], 16, a, {"ellip": Vector2(ankle_rx * 1.06, ankle_rz * 1.06)})
			om.set_style(M.METAL, P.NONE, 6.0, Color(0.84, 0.86, 0.90))
			om.rounded_box(xf_foot.translated_local(Vector3(0.0, lift * 0.72, sz * 0.04)), Vector3(sx * 1.55, sy * 0.24, sz * 1.75), sy * 0.06, Color(0.84, 0.86, 0.90))
			# 4 chunky colorful side wheels!
			var wr := sy * 0.42
			for wz_s: float in [-0.55, 0.55]:
				om.set_style(M.METAL, P.NONE, 6.0, Color(0.75, 0.78, 0.84))
				om.tube_path(PackedVector3Array([xf_foot * Vector3(-sx * 1.24, wr, sz * wz_s), xf_foot * Vector3(sx * 1.24, wr, sz * wz_s)]), PackedFloat32Array([sy * 0.10, sy * 0.10]), 6, Color(0.75, 0.78, 0.84))
				om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b)
				for wx_s: float in [-1.0, 1.0]:
					om.torus(xf_foot * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(wx_s * sx * 1.16, wr, sz * wz_s)), wr * 0.72, wr * 0.36, 12, 6, b)
			# Front rubber toe stopper!
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b.darkened(0.15))
			om.ellipsoid(xf_foot.translated_local(Vector3(0.0, wr * 0.9, sz * 1.08)), Vector3(sx * 0.34, wr * 0.62, sx * 0.34), b.darkened(0.15), 5, 8)

		"pumpkin_booties":
			# Halloween plump 6-lobed ribbed orange pumpkin booties with scalloped leafy-green ankle collars!
			om.set_style(M.CLOTH, P.NONE, 7.0, a.darkened(0.16))
			for k in 6:
				var ang := TAU * float(k) / 6.0
				om.ellipsoid(xf_foot.translated_local(foot_c + Vector3(cos(ang) * sx * 0.34, 0.0, sin(ang) * sz * 0.30)), Vector3(sx * 0.78, sy * 1.02, sz * 0.82), a if k % 2 == 0 else a.darkened(0.05), 6, 10)
			# Scalloped leafy green ankle collar!
			om.set_style(M.CLOTH, P.NONE, 8.0, b)
			var ch := minf(boot_h * 0.65, ankle_off.y * 1.05)
			om.lathe(xf_foot.translated_local(shaft_c), [
				Vector2(1.06, sy * 0.95), Vector2(1.28, ch), Vector2(1.02, ch + sy * 0.14),
			], 18, b, {"ellip": Vector2(ankle_rx * 1.12, ankle_rz * 1.12), "wave_amp": sy * 0.22, "wave_freq": 6.0})

		"bunny_slippers":
			# Super-fluffy plush Easter/cozy bunny slippers with floppy ears, tiny pink noses & bead eyes!
			om.set_style(M.PLUSH_FUR, P.NONE, 8.0, a)
			om.ellipsoid(xf_foot.translated_local(foot_c + Vector3(0.0, sy * 0.06, sz * 0.06)), Vector3(sx * 1.14, sy * 1.06, sz * 1.16), a, 7, 14, 0.08, side * 2.0)
			om.torus(xf_foot.translated_local(shaft_c + Vector3(0.0, sy * 1.18, 0.0)), 1.08, sy * 0.24, 16, 6, b, 0.0, TAU, Vector3(ankle_rx * 1.08, 1.0, ankle_rz * 1.08))
			# Twin cute floppy plush bunny ears + pink nose + bead eyes on every toe!
			for es: float in [-1.0, 1.0]:
				var ex := Transform3D(Basis(Vector3.BACK, -es * 0.42) * Basis(Vector3.RIGHT, 0.35), Vector3(es * sx * 0.42, sy * 1.45, sz * 0.45))
				om.set_style(M.PLUSH_FUR, P.NONE, 8.0, a)
				om.ellipsoid(xf_foot * ex, Vector3(sx * 0.26, sy * 0.85, sz * 0.18), a, 5, 8)
				om.set_style(M.VELVET_FELT, P.NONE, 6.0, b)
				om.ellipsoid(xf_foot * ex.translated_local(Vector3(0.0, 0.0, sz * 0.12)), Vector3(sx * 0.14, sy * 0.58, sz * 0.08), b, 4, 6)
				om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color(0.08, 0.08, 0.10))
				om.ellipsoid(xf_foot.translated_local(Vector3(es * sx * 0.36, sy * 1.08, sz * 0.96)), Vector3(sx * 0.12, sx * 0.12, sx * 0.10), Color(0.08, 0.08, 0.10), 4, 6)
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color(1.0, 0.52, 0.66))
			om.ellipsoid(xf_foot.translated_local(Vector3(0.0, sy * 0.88, sz * 1.16)), Vector3(sx * 0.18, sy * 0.15, sx * 0.14), Color(1.0, 0.52, 0.66), 4, 8)

		"snow_boots":
			# Cozy suede winter boot with rugged winter sole & thick billowy fluffy sherpa fur top cuff!
			om.set_style(M.LEATHER, P.NONE, 7.0, dark_sole)
			om.lathe(xf_foot.translated_local(Vector3(0.0, 0.0, sz * 0.05)), [
				Vector2(1.02, 0.0), Vector2(1.08, sy * 0.30),
			], 18, dark_sole, {"ellip": Vector2(sx * 1.08, sz * 1.10), "cap_bottom": true})
			om.set_style(M.LEATHER, P.STITCHING, 7.0, b)
			om.ellipsoid(xf_foot.translated_local(foot_c), Vector3(sx * 1.08, sy * 0.98, sz * 1.08), a, 7, 14)
			om.lathe(xf_foot.translated_local(shaft_c), [
				Vector2(1.06, sy * 0.45), Vector2(1.10, boot_h * 0.88),
			], 18, a, {"ellip": Vector2(ankle_rx * 1.10, ankle_rz * 1.10)})
			om.set_style(M.PLUSH_FUR, P.NONE, 8.0, b)
			om.torus(xf_foot.translated_local(shaft_c + Vector3(0.0, boot_h * 0.92, 0.0)), 1.12, sy * 0.40, 18, 8, b, 0.0, TAU, Vector3(ankle_rx * 1.12, 1.0, ankle_rz * 1.12))

		_:
			om.set_style(M.CLOTH, P.NONE, 6.0, b)
			om.ellipsoid(xf_foot.translated_local(foot_c), Vector3(sx, sy, sz), a)


# ---------------------------------------------------------------------------
# SKINNED GARMENTS (torso clothes, draped neckwear, AND 4-paw footwear!)
# ---------------------------------------------------------------------------

static func build_skinned_garment(item: Dictionary, _kitten: Kitten, fit: Dictionary, icon := false) -> ArrayMesh:
	var om := OutfitMesh.new()
	var info: Dictionary = fit.info
	var a: Color = item.colors[0]
	var b: Color = item.colors[1]
	var shape: String = str(item.get("shape", ""))
	var slot: int = int(item.get("slot", 0))
	var fur_b: float = fit.fur_body
	var fur_ch: float = fit.fur_chest
	var fur_n: float = fit.fur_neck
	var L: float = fit.body_length
	var gold := Color(1.0, 0.84, 0.32)

	# --- 4-PAW SKINNED FOOTWEAR (1 draw call for all 4 shoes!) ----------
	if slot == OutfitCatalog.Slot.PAWS:
		var paws: Array = info.get("paws", [])
		var fur_paw: float = fit.fur_m * 0.34 * 0.85
		var leg_h: float = float(info.get("leg_height", 0.095))
		var max_boot_h := clampf(leg_h * 0.56, 0.032, 0.068)
		for paw_d in paws:
			var pc: Vector3 = paw_d.center
			var ank: Vector3 = paw_d.ankle
			var pr: Vector3 = paw_d.paw_r
			var ar: Vector2 = paw_d.ankle_r
			var side_v: float = float(paw_d.side)
			var b_paw: int = int(paw_d.bone_paw)
			var b_low: int = int(paw_d.bone_lower)
			var paw_skin := func(pos: Vector3) -> Array:
				if pos.y <= ank.y:
					return [b_paw, 1.0]
				var k := clampf((pos.y - ank.y) / 0.028, 0.0, 0.65)
				return [b_paw, 1.0 - k, b_low, k]
			om.set_skin_func(paw_skin)
			var xf_foot := Transform3D(Basis.IDENTITY, Vector3(pc.x, 0.0, pc.z))
			var ankle_off := Vector3(ank.x - pc.x, ank.y, ank.z - pc.z)
			_build_single_shoe(
				om, shape, a, b, xf_foot,
				pr.x + fur_paw + 0.003,
				pr.y + fur_paw * 0.65 + 0.0025,
				pr.z + fur_paw + 0.004,
				ankle_off,
				ar.x + fur_paw + 0.0035,
				ar.y + fur_paw + 0.0035,
				max_boot_h,
				side_v
			)
		return om.commit(null, true)

	var torso_skin := func(pos: Vector3) -> Array:
		return _torso_weights(info, pos.z)

	match shape:
		"sweater", "hoodie":
			var is_hood := shape == "hoodie"
			om.set_skin_func(torso_skin)
			var u_steps := 16
			var ang_segs := 28
			var s_grid: Array = []
			for r_i in u_steps + 1:
				var t := float(r_i) / u_steps
				var u := lerpf(0.14, 0.93, t)
				var sec := KittenBuilder.body_section(info, u)
				var c: Vector3 = sec.center
				# Ease the cloth over the rib cage, with a gathered waist at each cuff.
				var ease := fur_b + 0.003 + 0.003 * sin(PI * t) * (1.0 + 0.42 * cos(t * TAU * 4.0))
				var rx_s: float = float(sec.rx) + ease
				var ry_s: float = float(sec.ry) + ease
				var row := PackedVector3Array()
				for c_i in ang_segs + 1:
					var ang := TAU * float(c_i % ang_segs) / ang_segs
					var cy_v := cos(ang)
					var z_shift := (-cy_v) * (1.0 - t / 0.25) * L * 0.16 if (t < 0.25 and cy_v < 0.0) else 0.0
					row.append(Vector3(sin(ang) * rx_s, c.y + cy_v * ry_s, c.z + z_shift))
				s_grid.append(row)
			om.set_style(M.CLOTH if is_hood else M.KNIT, P.STITCHING if is_hood else P.STRIPES, 7.0, b if is_hood else a.lerp(b, 0.64))
			om.wing_sheet(s_grid, a, a.darkened(0.05), true, 0.006, 0.88)
			om.set_style(M.KNIT, P.NONE, 10.0, b)
			for end_idx in [0, u_steps]:
				var ring_pts := PackedVector3Array()
				var ring_row: PackedVector3Array = s_grid[end_idx]
				for k in ang_segs:
					ring_pts.append(ring_row[k])
				om.tube_path(ring_pts, _const_radii(ang_segs, 0.011 if end_idx == u_steps else 0.0085), 8, b, true)
			# Sew a little team badge into each flank, using the same skin weights.
			var badge_row: PackedVector3Array = s_grid[6]
			for side: int in [-1, 1]:
				var anchor := badge_row[7 if side > 0 else 21]
				var badge := Transform3D(Basis(Vector3.UP, side * PI * 0.5), anchor)
				om.set_style(M.VELVET_FELT, P.NONE, 6.0, b)
				om.ellipsoid(badge, Vector3(0.022, 0.022, 0.006), a.darkened(0.28), 7, 12)
				om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
				om.star3d(badge.translated_local(Vector3(0.0, 0.0, 0.006)), 0.017, 0.008, 0.005, 5, b)
			if is_hood:
				# Adorable sculpted resting folded hoodie hood at the nape + twin knotted drawstrings at chest!
				var hood_skin := func(_pos: Vector3) -> Array:
					return [B.CHEST, 0.65, B.NECK, 0.35]
				om.set_skin_func(hood_skin)
				var sec_h := KittenBuilder.body_section(info, 0.82)
				var hc_p := Vector3(0.0, (sec_h.center as Vector3).y + float(sec_h.ry) + fur_b + 0.022, (sec_h.center as Vector3).z - 0.012)
				om.set_style(M.CLOTH, P.STITCHING, 6.0, b)
				om.ellipsoid(Transform3D(Basis(Vector3.RIGHT, -0.25), hc_p), Vector3(float(sec_h.rx) * 0.86, 0.028, 0.052), a.darkened(0.05), 7, 14)
				# Little cat ears on the hood, lined in the trim colour.
				for sx: float in [-1.0, 1.0]:
					var eb := hc_p + Vector3(sx * float(sec_h.rx) * 0.48, 0.018, -0.004)
					var ear_b := Basis(Vector3.BACK, -sx * 0.32) * Basis(Vector3.RIGHT, -0.2)
					om.set_style(M.CLOTH, P.STITCHING, 6.0, b)
					om.lathe(Transform3D(ear_b, eb), [Vector2(0.017, 0.0), Vector2(0.011, 0.02), Vector2(0.0, 0.036)], 10, a.darkened(0.05),
						{"cap_bottom": true, "ellip": Vector2(1.0, 0.55)})
					om.set_style(M.VELVET_FELT, P.NONE, 6.0, b)
					om.ellipsoid(Transform3D(ear_b, eb + ear_b * Vector3(0.0, 0.014, 0.007)), Vector3(0.008, 0.013, 0.003), b, 4, 8)
				om.set_style(M.CLOTH, P.NONE, 8.0, b)
				var sec_f := KittenBuilder.body_section(info, 0.94)
				var fc_p := Vector3(0.0, (sec_f.center as Vector3).y - float(sec_f.ry) * 0.25, (sec_f.center as Vector3).z + float(sec_f.ry) * 0.92 + fur_ch + 0.008)
				# Drawstrings at her chest (the side-on wardrobe picture leaves them off).
				for sx: float in ([] if icon else [-1.0, 1.0]):
					var dp := PackedVector3Array([fc_p + Vector3(sx * 0.014, 0.016, 0.0), fc_p + Vector3(sx * 0.016, -0.024, 0.004)])
					om.tube_path(dp, PackedFloat32Array([0.0032, 0.0028]), 6, b)
					om.ellipsoid(Transform3D(Basis.IDENTITY, dp[1]), Vector3(0.005, 0.005, 0.005), b, 4, 6)

		"sundress":
			# Fitted satin storybook bodice + gracefully flared polka-dot ruffled skirt + big back sash bow!
			om.set_skin_func(torso_skin)
			var u_bod := 10
			var ang_s := 28
			var bod_grid: Array = []
			for r_i in u_bod + 1:
				var u := lerpf(0.46, 0.90, float(r_i) / u_bod)
				var sec := KittenBuilder.body_section(info, u)
				var c: Vector3 = sec.center
				var ease := fur_b + 0.004 + 0.002 * sin(PI * r_i / u_bod)
				var rx_s: float = float(sec.rx) + ease
				var ry_s: float = float(sec.ry) + ease
				var row := PackedVector3Array()
				for c_i in ang_s + 1:
					var ang := TAU * float(c_i % ang_s) / ang_s
					row.append(Vector3(sin(ang) * rx_s, c.y + cos(ang) * ry_s, c.z))
				bod_grid.append(row)
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			om.wing_sheet(bod_grid, a, b, true, 0.005, 0.88)
			# Flared ruffled polka-dot storybook skirt from u = 0.46 back to u = 0.06!
			var sk_grid: Array = []
			var sec_w := KittenBuilder.body_section(info, 0.46)
			var wc: Vector3 = sec_w.center
			var wrx: float = float(sec_w.rx) + fur_b + 0.006
			var wry: float = float(sec_w.ry) + fur_b + 0.006
			var segs_sk := 72
			for r_i in 7:
				var v := float(r_i) / 6.0
				var u := lerpf(0.46, 0.06, v)
				var sec := KittenBuilder.body_section(info, u)
				var c: Vector3 = sec.center
				var row := PackedVector3Array()
				for c_i in segs_sk + 1:
					var ang := TAU * float(c_i % segs_sk) / segs_sk
					var pleat := sin(ang * 10.0) * 0.006 * v
					var rx_k: float = maxf(float(sec.rx) + fur_b + 0.008, wrx) + v * 0.048 + pleat
					var ry_k: float = maxf(float(sec.ry) + fur_b + 0.008, wry) + v * 0.040 + pleat
					row.append(Vector3(sin(ang) * rx_k, c.y + cos(ang) * ry_k, c.z))
				sk_grid.append(row)
			om.set_style(M.CLOTH, P.POLKA_DOTS, 7.0, b)
			om.wing_sheet(sk_grid, a, b, true, 0.0045, 0.88)
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, a)
			var hem: PackedVector3Array = sk_grid.back().slice(0, segs_sk)
			om.tube_path(hem, _const_radii(segs_sk, 0.0035), 6, b, true)
			# Satin waist sash + big sculpted back ribbon bow!
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			var sash_pts := PackedVector3Array()
			for k in 28:
				var ang := TAU * float(k) / 28.0
				sash_pts.append(Vector3(sin(ang) * (wrx + 0.003), wc.y + cos(ang) * (wry + 0.003), wc.z))
			om.tube_path(sash_pts, _const_radii(28, 0.0085), 7, b, true)
			var bp := Vector3(0.0, wc.y + wry + 0.012, wc.z)
			for sx: float in [-1.0, 1.0]:
				om.ellipsoid(Transform3D(Basis(Vector3.UP, sx * 0.3), bp + Vector3(sx * 0.028, 0.005, -0.004)), Vector3(0.030, 0.012, 0.018), b, 5, 10)
			om.ellipsoid(Transform3D(Basis.IDENTITY, bp + Vector3(0.0, 0.006, 0.0)), Vector3(0.012, 0.012, 0.012), a, 4, 8)

		"pumpkin_cape":
			om.set_skin_func(torso_skin)
			var cloak_at := func(s_u: float, v: float) -> Vector3:
				var u := lerpf(0.88, -0.02, v)
				var sec := KittenBuilder.body_section(info, clampf(u, 0.0, 1.0))
				var c: Vector3 = sec.center
				var rx_s: float = float(sec.rx) + fur_b + 0.005 + v * 0.020
				var ry_s: float = float(sec.ry) + fur_b + 0.007
				var ang := s_u * lerpf(0.60, 1.30, pow(v, 0.8))
				return Vector3(sin(ang) * rx_s, c.y + cos(ang) * ry_s + 0.004 * (1.0 - v) - 0.014 * maxf(0.0, -u), -L * 0.5 + u * L)
			pumpkin_cloak(om, cloak_at, a, b, float(KittenBuilder.body_section(info, 0.5).ry), 0.0055)
			# A vine cord round her neck, tied with a little leaf at her throat.
			var vine_skin := func(_pos: Vector3) -> Array:
				return [B.NECK, 0.65, B.CHEST, 0.35]
			om.set_skin_func(vine_skin)
			var pn: Vector3 = (fit.neck_base as Vector3).lerp(fit.neck_top, 0.34)
			var pb: Basis = fit.neck_basis
			var prx: float = fit.neck_r_mid + fur_n * 0.86 + 0.005
			var prz: float = fit.neck_r_mid * 1.08 + fur_n * 0.94 + 0.006
			om.set_style(M.CLOTH, P.NONE, 7.0, b)
			om.torus(Transform3D(pb, pn), 1.0, 0.005, 22, 7, b.darkened(0.15), 0.0, TAU, Vector3(prx, 1.0, prz))
			var tie := pn + pb * Vector3(0.0, 0.0, prz + 0.004)
			for sx: float in [-1.0, 1.0]:
				om.ellipsoid(Transform3D(Basis(Vector3.BACK, sx * 0.7), tie + Vector3(sx * 0.010, -0.004, 0.002)), Vector3(0.011, 0.005, 0.004), b, 4, 8)
			om.ellipsoid(Transform3D(Basis.IDENTITY, tie), Vector3(0.0045, 0.0045, 0.0045), b.darkened(0.3), 4, 6)

		"cape":
			om.set_skin_func(torso_skin)
			var u_steps := 14
			var w_segs := 16
			var c_grid: Array = []
			for r_i in u_steps + 1:
				var v := float(r_i) / u_steps
				var u := lerpf(0.88, -0.10, v)
				var sec := KittenBuilder.body_section(info, clampf(u, 0.0, 1.0))
				var c: Vector3 = sec.center
				var z_val := -L * 0.5 + u * L
				var rx_s: float = float(sec.rx) + fur_b + 0.004 + v * 0.022
				var ry_s: float = float(sec.ry) + fur_b + 0.006
				var span_ang := lerpf(0.56, 1.32, pow(v, 0.80))
				var row := PackedVector3Array()
				for c_i in w_segs + 1:
					var s_u := lerpf(-1.0, 1.0, float(c_i) / w_segs)
					var ang := s_u * span_ang
					var pleat := sin(s_u * PI * 2.5) * 0.008 * v * v
					row.append(Vector3(sin(ang) * (rx_s + pleat), c.y + cos(ang) * (ry_s + pleat) + 0.004 * (1.0 - v) - 0.014 * maxf(0.0, -u), z_val))
				c_grid.append(row)
			om.set_style(M.VELVET_FELT, P.GOLD_TRIM, 6.0, gold)
			om.wing_sheet(c_grid, a, gold, true, 0.0055, 0.88, b)
			# Gold cord round her neck with a jewelled clasp.
			var neck_skin := func(_pos: Vector3) -> Array:
				return [B.NECK, 0.65, B.CHEST, 0.35]
			om.set_skin_func(neck_skin)
			var nb: Vector3 = fit.neck_base
			var nt: Vector3 = fit.neck_top
			var nc := nb.lerp(nt, 0.34)
			var n_basis: Basis = fit.neck_basis
			var col_rx: float = fit.neck_r_mid + fur_n * 0.86 + 0.005
			var col_rz: float = fit.neck_r_mid * 1.08 + fur_n * 0.94 + 0.006
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.10)
			om.torus(Transform3D(n_basis, nc), 1.0, 0.0055, 22, 7, gold, 0.0, TAU, Vector3(col_rx, 1.0, col_rz))
			var clasp_pos := nc + n_basis * Vector3(0.0, 0.0, col_rz + 0.004)
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.25)
			om.gem(Transform3D(_basis_y(n_basis.z), clasp_pos), 0.014, 0.009, 6, b)

		"tutu":
			om.set_skin_func(torso_skin)
			var sec := KittenBuilder.body_section(info, 0.36)
			var wc: Vector3 = sec.center
			var wrx: float = float(sec.rx) + fur_b + 0.005
			var wry: float = float(sec.ry) + fur_b + 0.005
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			var wb_pts := PackedVector3Array()
			for k in 28:
				var ang := TAU * float(k) / 28.0
				wb_pts.append(Vector3(sin(ang) * wrx, wc.y + cos(ang) * wry, wc.z))
			om.tube_path(wb_pts, _const_radii(28, 0.0095), 8, b, true)
			var bow_p := Vector3(0.0, wc.y + wry + 0.010, wc.z)
			for sx: float in [-1.0, 1.0]:
				om.ellipsoid(Transform3D(Basis(Vector3.UP, sx * 0.25), bow_p + Vector3(sx * 0.022, 0.004, -0.004)), Vector3(0.024, 0.010, 0.016), b, 5, 10)
			om.ellipsoid(Transform3D(Basis.IDENTITY, bow_p + Vector3(0.0, 0.005, 0.0)), Vector3(0.010, 0.010, 0.010), a, 4, 8)
			var tier_cols := [a, b, a.lightened(0.22)]
			for tier in 3:
				om.set_style(T.TULLE, P.NONE, 6.0, b, 0.0, 0.0, true)
				var g: Array = []
				var segs_t := 40
				var flare := 0.068 - float(tier) * 0.011
				var z_off := wc.z - float(tier) * 0.012
				for r_i in 5:
					var v := float(r_i) / 4.0
					var row := PackedVector3Array()
					for c_i in segs_t + 1:
						var ang := TAU * float(c_i % segs_t) / segs_t
						var wave := sin(ang * 14.0 + float(tier) * 1.6) * 0.011 * v
						row.append(Vector3(sin(ang) * (wrx + v * (flare + wave)), wc.y + cos(ang) * (wry + v * (flare * 0.85 + wave)), z_off - v * (0.042 + float(tier) * 0.008) + wave * 0.6))
					g.append(row)
				om.wing_sheet(g, tier_cols[tier], b, false, 0.0, 0.92)

		"shell":
			om.set_skin_func(torso_skin)
			var u_steps := 12
			var a_segs := 18
			var sh_grid: Array = []
			for r_i in u_steps + 1:
				var v := float(r_i) / u_steps
				var sec := KittenBuilder.body_section(info, lerpf(0.10, 0.86, v))
				var c: Vector3 = sec.center
				var dome_l := sin(v * PI)
				var rx_s: float = float(sec.rx) + fur_b + 0.006 + dome_l * 0.012
				var ry_s: float = float(sec.ry) + fur_b + 0.006 + dome_l * 0.028
				var row := PackedVector3Array()
				for c_i in a_segs + 1:
					var ang := lerpf(-1.0, 1.0, float(c_i) / a_segs) * PI * 0.56
					row.append(Vector3(sin(ang) * rx_s, c.y + cos(ang) * ry_s, c.z))
				sh_grid.append(row)
			om.set_style(M.FEATHER_HORN, P.HEX_SCUTE, 5.0, b)
			om.wing_sheet(sh_grid, a, b, true, 0.009, 0.86, b.darkened(0.25))
			om.set_style(M.FEATHER_HORN, P.NONE, 6.0, b)
			for k in 4:
				var u := lerpf(0.24, 0.72, float(k) / 3.0)
				var sec := KittenBuilder.body_section(info, u)
				var c: Vector3 = sec.center
				var top_y: float = c.y + float(sec.ry) + fur_b + 0.010 + sin(((u - 0.10) / 0.76) * PI) * 0.028
				om.ellipsoid(Transform3D(Basis.IDENTITY, Vector3(0.0, top_y, c.z)), Vector3(0.028, 0.009, 0.026), b if k % 2 == 0 else a.lightened(0.18), 5, 6)
			var rim_pts := PackedVector3Array()
			for r_i in u_steps + 1:
				rim_pts.append((sh_grid[r_i] as PackedVector3Array)[a_segs])
			for r_i in range(u_steps, -1, -1):
				rim_pts.append((sh_grid[r_i] as PackedVector3Array)[0])
			om.tube_path(rim_pts, _const_radii(rim_pts.size(), 0.0095), 7, b, true)
			om.set_style(M.LEATHER, P.STITCHING, 7.0, gold)
			for u_st in [0.30, 0.72]:
				var sec := KittenBuilder.body_section(info, u_st)
				var c: Vector3 = sec.center
				var rx_st: float = float(sec.rx) + fur_b + 0.006
				var ry_st: float = float(sec.ry) + fur_b + 0.006
				var st_pts := PackedVector3Array()
				var st_nrm := PackedVector3Array()
				for k in 15:
					var ang := lerpf(PI * 0.52, PI * 1.48, float(k) / 14.0)
					st_pts.append(Vector3(sin(ang) * rx_st, c.y + cos(ang) * ry_st, c.z))
					st_nrm.append(Vector3(sin(ang), cos(ang), 0.0).normalized())
				om.ribbon_path(st_pts, st_nrm, _const_radii(15, 0.014), 0.004, Color(0.32, 0.22, 0.16))

		"scarf":
			var nm: Vector3 = fit.neck_mid
			var nb_basis: Basis = fit.neck_basis
			var col_rx: float = fit.neck_r_mid + fur_n * 0.88 + 0.005
			var col_rz: float = fit.neck_r_mid * 1.08 + fur_n * 0.96 + 0.006
			om.set_skin_func(func(_pos: Vector3) -> Array: return [B.NECK, 0.85, B.CHEST, 0.15])
			om.set_style(M.KNIT, P.PLAID, 5.5, b)
			om.torus(Transform3D(nb_basis, nm + nb_basis.y * 0.008), 1.0, 0.016, 26, 10, a, 0.0, TAU, Vector3(col_rx, 1.0, col_rz))
			om.torus(Transform3D(nb_basis, nm - nb_basis.y * 0.011), 1.0, 0.015, 26, 10, a, 0.0, TAU, Vector3(col_rx * 1.03, 1.0, col_rz * 1.03))
			var knot_p := nm + nb_basis * Vector3(0.016, -0.008, col_rz + 0.010)
			om.ellipsoid(Transform3D(nb_basis, knot_p), Vector3(0.022, 0.018, 0.018), b, 6, 10)
			var sec_front := KittenBuilder.body_section(info, 0.96)
			var chest_z: float = (sec_front.center as Vector3).z + float(sec_front.ry) * 0.85 + fur_ch + 0.008
			om.set_skin_func(func(pos: Vector3) -> Array:
				var k := clampf((nm.y - pos.y) / 0.075, 0.0, 1.0)
				return [B.NECK, 1.0 - k, B.CHEST, k])
			for tail_i in 2:
				var sx := 0.022 if tail_i == 0 else -0.008
				var t_len := 0.078 if tail_i == 0 else 0.056
				var t_pts := PackedVector3Array()
				var t_nrm := PackedVector3Array()
				for k in 6:
					var f := float(k) / 5.0
					t_pts.append(Vector3(sx + f * (0.008 if tail_i == 0 else -0.006), knot_p.y - f * t_len, maxf(knot_p.z + f * 0.006, chest_z + 0.005) + (0.007 if tail_i == 0 else 0.0)))
					t_nrm.append(Vector3(0.0, 0.15, 1.0).normalized())
				om.set_style(M.KNIT, P.STRIPES, 6.0, b)
				om.ribbon_path(t_pts, t_nrm, PackedFloat32Array([0.028, 0.030, 0.032, 0.033, 0.034, 0.035]), 0.0085, a)
				om.set_style(M.KNIT, P.NONE, 8.0, b)
				var end_p: Vector3 = t_pts[5]
				for fr in 5:
					var fx := lerpf(-0.014, 0.014, float(fr) / 4.0)
					om.tube_path(PackedVector3Array([end_p + Vector3(fx, 0.0, 0.0), end_p + Vector3(fx * 1.1, -0.015, 0.002)]), PackedFloat32Array([0.0024, 0.0018]), 5, b)

		"bandana":
			var nm: Vector3 = fit.neck_mid
			var nb_basis: Basis = fit.neck_basis
			var col_rx: float = fit.neck_r_mid + fur_n * 0.88 + 0.005
			var col_rz: float = fit.neck_r_mid * 1.08 + fur_n * 0.96 + 0.006
			om.set_skin_func(func(_pos: Vector3) -> Array: return [B.NECK, 0.85, B.CHEST, 0.15])
			om.set_style(M.CLOTH, P.POLKA_DOTS, 7.0, b)
			om.torus(Transform3D(nb_basis, nm), 1.0, 0.010, 26, 8, a, 0.0, TAU, Vector3(col_rx, 1.0, col_rz))
			om.ellipsoid(Transform3D(nb_basis, nm + nb_basis * Vector3(0.0, 0.0, -col_rz - 0.004)), Vector3(0.013, 0.010, 0.010), a.darkened(0.08), 5, 8)
			var sec_front := KittenBuilder.body_section(info, 0.96)
			var chest_z: float = (sec_front.center as Vector3).z + float(sec_front.ry) * 0.90 + fur_ch + 0.018
			om.set_skin_func(func(pos: Vector3) -> Array:
				var k := clampf((nm.y - pos.y) / 0.070, 0.0, 1.0)
				return [B.NECK, 1.0 - k, B.CHEST, k])
			var b_grid: Array = []
			for r_i in 7:
				var v := float(r_i) / 6.0
				var row := PackedVector3Array()
				var ang_span := lerpf(0.95, 0.06, v)
				for c_i in 9:
					var u := lerpf(-1.0, 1.0, float(c_i) / 8.0)
					var ang := u * ang_span
					var base_p := nm + nb_basis * Vector3(sin(ang) * (col_rx * 1.04), -v * 0.068, cos(ang) * (col_rz * 1.04))
					base_p.z = maxf(base_p.z, chest_z * v + base_p.z * (1.0 - v)) + sin(u * PI * 2.0) * 0.003 * v
					row.append(base_p)
				b_grid.append(row)
			om.set_style(M.CLOTH, P.POLKA_DOTS, 7.0, b)
			om.wing_sheet(b_grid, a, b, true, 0.004, 0.88)

	return om.commit(null, true)

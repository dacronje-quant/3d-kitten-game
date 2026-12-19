class_name OutfitShapesHead
extends RefCounted
## Sculpted procedural geometry builders for Head / Hat (33 shapes),
## Face / Glasses / Masks (13 shapes), and Mouth-held items (10 shapes).

const M := OutfitMesh.Mat
const P := OutfitMesh.Pat
const T := OutfitMesh.Trans


static func _basis_y(dir: Vector3) -> Basis:
	var y := dir.normalized() if dir.length_squared() > 1e-10 else Vector3.UP
	var ref := Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


static func _face_wrap(x: float, y: float, z_off: float, curve_r: float) -> Vector3:
	return Vector3(x, y, z_off - (x * x) / (2.0 * maxf(curve_r, 0.5)))


static func _const_radii(n: int, r: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	out.fill(r)
	return out


static func _skull_strap_pts(p: Dictionary, tilt_z: float, y_off: float,
		start_ang: float, end_ang: float, steps: int, clearance := 0.04) -> Dictionary:
	var rx: float = float(p.head_rx) + clearance
	var ry: float = float(p.head_ry) + clearance
	var rzf: float = maxf(-float(p.hc_z) * 0.92, 0.82) + clearance
	var rzb: float = float(p.head_rz_b) + clearance
	var hc := Vector3(0.0, float(p.hc_y), float(p.hc_z))
	var rot := Basis(Vector3.BACK, tilt_z)
	var pts := PackedVector3Array()
	var nrms := PackedVector3Array()
	for i in steps + 1:
		var t := float(i) / steps
		var ang := lerpf(start_ang, end_ang, t)
		var dir_local := rot * Vector3(sin(ang), y_off, cos(ang)).normalized()
		var rz := rzf if dir_local.z >= 0.0 else rzb
		var surf := Vector3(dir_local.x * rx, dir_local.y * ry, dir_local.z * rz)
		pts.append(hc + surf)
		nrms.append(Vector3(surf.x / (rx * rx), surf.y / (ry * ry), surf.z / (rz * rz)).normalized())
	return {"pts": pts, "nrms": nrms}


# ---------------------------------------------------------------------------
# SLOT 1: HATS (33 shapes) — origin at crown_top, +Z forward, units = Rh
# ---------------------------------------------------------------------------

static func build_hat(om: OutfitMesh, shape: String, a: Color, b: Color, p: Dictionary, item: Dictionary) -> void:
	var X := Transform3D.IDENTITY
	var hrx: float = float(p.head_rx)
	var hrz: float = float(p.head_rz)
	var ellip := Vector2(hrx * 0.88, hrz * 0.88)
	var ear_cut := {
		"x": float(p.ear_x),
		"z": float(p.ear_z),
		"rx": maxf(float(p.ear_w) * 0.56, 0.28),
		"lift": 0.24 if float(p.ear_fold) < 0.5 else 0.14,
		"y_max": 0.05,
	}
	var gap_r := clampf(float(p.ear_gap) * 1.12, 0.34, 0.58)
	# Headbands curve over the crown when worn; the wardrobe pictures leave them off.
	var icon := bool(p.get("icon", false))
	var gold := Color(1.0, 0.82, 0.30)

	match shape:
		"beanie":
			om.set_style(M.KNIT, P.STRIPES, 7.0, a.darkened(0.14))
			var dome_prof := [
				Vector2(0.84, -0.30), Vector2(0.86, -0.16), Vector2(0.82, 0.04),
				Vector2(0.68, 0.26), Vector2(0.42, 0.42), Vector2(0.12, 0.49), Vector2(0.0, 0.50),
			]
			om.lathe(X, dome_prof, 36, a, {"ellip": ellip, "ear_cutouts": ear_cut, "ao_bot": 0.84, "u_rep": 2.0, "cap_bottom": true})
			om.set_style(M.KNIT, P.NONE, 9.0, b.darkened(0.1))
			var cuff_prof := [
				Vector2(0.82, -0.34), Vector2(0.92, -0.31), Vector2(0.94, -0.20),
				Vector2(0.91, -0.11), Vector2(0.83, -0.10),
			]
			om.lathe(X, cuff_prof, 36, b, {"ellip": ellip, "ear_cutouts": ear_cut, "ao_bot": 0.82, "u_rep": 2.5})
			# A sewn-on patch follows the front of the folded brim.
			var label := X.translated(Vector3(0.0, -0.206, ellip.y * 0.94))
			om.set_style(M.LEATHER, P.NONE, 5.0, b)
			om.rounded_box(label, Vector3(0.27, 0.18, 0.045), 0.02, a.darkened(0.30))
			om.set_style(M.METAL, P.NONE, 4.0, gold)
			om.star3d(label.translated(Vector3(0.0, 0.0, 0.024)), 0.078, 0.039, 0.038, 5, gold)
			om.set_style(M.PLUSH_FUR, P.NONE, 8.0, b.lightened(0.1))
			om.ellipsoid(X.translated(Vector3(0.0, 0.58, 0.0)), Vector3(0.22, 0.20, 0.22), b, 8, 14, 0.14, 1.7, 0.84)

		"cap":
			om.set_style(M.CLOTH, P.STITCHING, 6.0, b)
			var cap_prof := [
				Vector2(0.82, -0.26), Vector2(0.84, -0.10), Vector2(0.76, 0.10),
				Vector2(0.56, 0.26), Vector2(0.24, 0.36), Vector2(0.0, 0.38),
			]
			om.lathe(X, cap_prof, 36, a, {"ellip": ellip, "ear_cutouts": ear_cut, "cap_bottom": true, "u_rep": 2.0})
			om.set_style(M.CLOTH, P.NONE, 8.0, a.darkened(0.15))
			for k in 6:
				var ang := TAU * float(k) / 6.0 + 0.52
				var pts := PackedVector3Array()
				for s_i in 6:
					var t := float(s_i) / 5.0
					var rr := lerpf(0.84, 0.05, t)
					var yy := lerpf(-0.18, 0.38, sin(t * PI * 0.5))
					pts.append(Vector3(cos(ang) * rr * ellip.x, yy, sin(ang) * rr * ellip.y))
				om.tube_path(pts, _const_radii(6, 0.016), 5, a.darkened(0.18), false, false)
			var patch := Transform3D(Basis(Vector3.RIGHT, -0.34), Vector3(0.0, 0.025, 0.797 * ellip.y))
			om.ellipsoid(patch, Vector3(0.167, 0.167, 0.038), b, 9, 16)
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 5.0, a)
			om.star3d(patch.translated_local(Vector3(0.0, 0.0, 0.04)), 0.123, 0.064, 0.04, 5, a)
			om.set_style(M.CLOTH, P.STITCHING, 5.0, a.lightened(0.35))
			var v_grid: Array = []
			for r_i in 6:
				var v := float(r_i) / 5.0
				var row := PackedVector3Array()
				for c_i in 11:
					var u := lerpf(-1.0, 1.0, float(c_i) / 10.0)
					var ang := u * 0.82
					var base_x := sin(ang) * 0.78 * ellip.x
					var base_z := cos(ang) * 0.78 * ellip.y
					var ext := v * (0.72 * (1.0 - 0.35 * u * u))
					row.append(Vector3(base_x * (1.0 + v * 0.12), -0.18 - 0.14 * u * u * (0.3 + 0.7 * v) - 0.06 * v, base_z + ext))
				v_grid.append(row)
			om.wing_sheet(v_grid, b, b.darkened(0.1), true, 0.045, 0.88, b.darkened(0.18))
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b)
			om.ellipsoid(X.translated(Vector3(0.0, 0.39, 0.0)), Vector3(0.09, 0.055, 0.09), b, 6, 10)

		"party_hat":
			var br := minf(gap_r * 1.08, 0.52)
			om.set_style(M.CLOTH, P.POLKA_DOTS, 4.5, b)
			om.lathe(X, [Vector2(br, -0.06), Vector2(br * 0.72, 0.32), Vector2(br * 0.38, 0.75), Vector2(0.04, 1.18), Vector2(0.0, 1.22)], 20, a, {"cap_bottom": true, "u_rep": 2.0, "ao_bot": 0.88})
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			for k in 14:
				var ang := TAU * float(k) / 14.0
				var p_f := Vector3(cos(ang) * (br + 0.03), -0.04, sin(ang) * (br + 0.03))
				om.ellipsoid(Transform3D(Basis(Vector3.UP, -ang), p_f), Vector3(0.095, 0.08, 0.11), b if k % 2 == 0 else a.lightened(0.35), 5, 8)
			om.set_style(M.PLUSH_FUR, P.NONE, 8.0, b)
			om.ellipsoid(X.translated(Vector3(0.0, 1.24, 0.0)), Vector3(0.16, 0.15, 0.16), b, 7, 12, 0.16, 2.3)

		"beret":
			var tilt := Transform3D(Basis(Vector3.BACK, 0.24) * Basis(Vector3.RIGHT, -0.08), Vector3(0.08, 0.04, -0.02))
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, a.lightened(0.15))
			om.lathe(tilt, [Vector2(0.46, -0.10), Vector2(0.68, -0.06), Vector2(0.92, 0.03), Vector2(0.96, 0.14), Vector2(0.82, 0.25), Vector2(0.46, 0.31), Vector2(0.0, 0.33)], 24, a, {"ellip": Vector2(1.04, 0.96), "cap_bottom": true, "ao_bot": 0.78, "top_col": a.lightened(0.08)})
			om.set_style(M.LEATHER, P.NONE, 6.0, a.darkened(0.35))
			om.torus(tilt.translated(Vector3(0.0, -0.08, 0.0)), 0.50, 0.045, 20, 8, a.darkened(0.38))
			om.set_style(M.VELVET_FELT, P.NONE, 6.0, a.darkened(0.18))
			var s_pts := PackedVector3Array([tilt * Vector3(0.0, 0.31, 0.0), tilt * Vector3(0.02, 0.41, 0.01), tilt * Vector3(0.07, 0.48, 0.02)])
			om.tube_path(s_pts, PackedFloat32Array([0.042, 0.032, 0.020]), 8, a.darkened(0.18))
			var brooch := tilt * Transform3D(Basis(Vector3.UP, 0.39), Vector3(0.37, 0.12, 0.84))
			om.set_style(M.METAL, P.NONE, 5.0, gold)
			om.star3d(brooch, 0.155, 0.084, 0.10, 5, gold)
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, b)
			om.ellipsoid(brooch.translated_local(Vector3(0.0, 0.0, 0.052)), Vector3.ONE * 0.05, b, 5, 8)

		"bow":
			var b_xf := Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0.0, 0.08, 0.24))
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			for sx: float in [-1.0, 1.0]:
				var loop_grid: Array = []
				for r_i in 9:
					var t := float(r_i) / 8.0
					var ang := lerpf(-PI * 0.42, PI * 0.42, t)
					var w_y := 0.28 * (0.45 + 0.55 * cos(ang))
					var row := PackedVector3Array()
					for c_i in 7:
						var loop_ang := float(c_i) / 6.0 * TAU
						var k_l := 0.5 - 0.5 * cos(loop_ang)
						var px := sx * (0.08 + 0.50 * k_l)
						var pz := sin(loop_ang) * 0.14 * (0.35 + 0.65 * k_l)
						var py := sin(ang) * w_y * (0.38 + 0.62 * k_l) + 0.06 * k_l
						row.append(b_xf * Vector3(px, py, pz))
					loop_grid.append(row)
				om.wing_sheet(loop_grid, a, a.lightened(0.14), true, 0.028, 0.84)
				var t_pts := PackedVector3Array([b_xf * Vector3(sx * 0.08, -0.02, 0.02), b_xf * Vector3(sx * 0.24, -0.16, 0.06), b_xf * Vector3(sx * 0.36, -0.32, 0.02)])
				om.ribbon_path(t_pts, PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK]), PackedFloat32Array([0.14, 0.18, 0.20]), 0.025, a.darkened(0.05))
			om.set_style(M.SATIN_SILK, P.NONE, 8.0, b)
			om.rounded_box(b_xf, Vector3(0.20, 0.24, 0.22), 0.07, b, 2)
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, Color.WHITE, 0.25)
			om.ellipsoid(b_xf.translated(Vector3(0.0, 0.0, 0.12)), Vector3(0.065, 0.065, 0.045), Color(1.0, 0.98, 0.94), 6, 10)

		"flower_crown":
			var v_rx := hrx * 0.74
			var v_rz := hrz * 0.74
			var vine_pts := PackedVector3Array()
			for k in 28:
				var ang := TAU * float(k) / 28.0
				vine_pts.append(Vector3(cos(ang) * v_rx, -0.24 + 0.05 * cos(ang * 2.0), sin(ang) * v_rz))
			om.set_style(M.CLOTH, P.NONE, 8.0, Color(0.25, 0.52, 0.22))
			om.tube_path(vine_pts, _const_radii(28, 0.044), 8, Color(0.32, 0.62, 0.28), true)
			var cols := [a, b, a.lightened(0.28), Color(1.0, 0.97, 0.92)]
			for k in 8:
				var ang := TAU * float(k) / 8.0 + PI * 0.5
				var pos := Vector3(cos(ang) * (v_rx + 0.025), -0.20 + 0.04 * cos(ang * 2.0), sin(ang) * (v_rz + 0.025))
				var out_d := Vector3(cos(ang) * 0.52, 0.86, sin(ang) * 0.52).normalized()
				om.petal_flower(Transform3D(_basis_y(out_d), pos), 0.22, 5, cols[k % cols.size()], Color(1.0, 0.88, 0.32), Color(0.32, 0.68, 0.30))

		"top_hat":
			var cr := minf(gap_r * 0.98, 0.50)
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, a.lightened(0.1))
			om.lathe(X, [Vector2(cr * 0.85, -0.05), Vector2(cr * 1.55, -0.05), Vector2(cr * 1.62, 0.0), Vector2(cr * 1.55, 0.045), Vector2(cr * 0.95, 0.02)], 24, a, {"wave_amp": 0.08, "wave_freq": 2.0, "ao_bot": 0.82})
			om.lathe(X, [Vector2(cr * 0.96, 0.0), Vector2(cr * 0.92, 0.35), Vector2(cr * 0.98, 0.78), Vector2(cr * 1.06, 1.05), Vector2(cr * 0.98, 1.08)], 22, a, {"cap_top": true, "cap_bottom": true, "top_col": a.lightened(0.08)})
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			om.lathe(X, [Vector2(cr * 0.99, 0.03), Vector2(cr * 0.98, 0.24)], 22, b)
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.1)
			om.rounded_box(X.translated(Vector3(0.0, 0.135, cr * 1.0)), Vector3(0.22, 0.19, 0.055), 0.02, gold)
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			om.rounded_box(X.translated(Vector3(0.0, 0.135, cr * 1.01)), Vector3(0.12, 0.10, 0.06), 0.015, b.darkened(0.15))

		"chef_hat":
			var cr := minf(gap_r * 1.05, 0.54)
			om.set_style(M.CLOTH, P.STITCHING, 6.0, a.darkened(0.12))
			om.lathe(X, [Vector2(cr, -0.06), Vector2(cr * 1.03, 0.36)], 20, a, {"cap_bottom": true, "ao_bot": 0.86})
			om.set_style(M.PLUSH_FUR, P.NONE, 7.0, a)
			for k in 6:
				var ang := TAU * float(k) / 6.0
				om.ellipsoid(X.translated(Vector3(cos(ang) * cr * 0.62, 0.56, sin(ang) * cr * 0.62)), Vector3(0.36, 0.34, 0.36), a, 7, 12, 0.06, float(k), 0.86)
			om.ellipsoid(X.translated(Vector3(0.0, 0.72, 0.0)), Vector3(0.42, 0.36, 0.42), a, 8, 14, 0.05, 9.0, 0.90)

		"cowboy_hat":
			om.set_style(M.LEATHER, P.STITCHING, 5.0, b)
			om.lathe(X, [Vector2(0.55, -0.08), Vector2(1.18, -0.06), Vector2(1.30, 0.02), Vector2(1.22, 0.07), Vector2(0.60, 0.01)], 26, a, {"ellip": Vector2(1.06, 0.94), "wave_amp": 0.20, "wave_freq": 2.0, "ao_bot": 0.80})
			om.set_style(M.LEATHER, P.NONE, 6.0, a.darkened(0.15))
			var cr := minf(gap_r * 1.15, 0.60)
			om.lathe(X, [Vector2(cr, -0.04), Vector2(cr * 0.96, 0.30), Vector2(cr * 0.82, 0.62), Vector2(cr * 0.55, 0.72), Vector2(0.0, 0.62)], 22, a, {"ellip": Vector2(0.95, 1.12), "cap_bottom": true, "top_col": a.lightened(0.08)})
			om.set_style(M.LEATHER, P.NONE, 8.0, b)
			om.torus(X.translated(Vector3(0.0, 0.07, 0.0)), cr * 0.98, 0.06, 22, 8, b, 0.0, TAU, Vector3(0.96, 1.1, 1.12))
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.15)
			om.star3d(X.translated(Vector3(0.0, 0.24, cr * 1.10)), 0.17, 0.075, 0.05, 5, gold)

		"sun_hat":
			om.set_style(M.STRAW, P.NONE, 6.5, a.darkened(0.18))
			om.lathe(X, [Vector2(0.64, -0.10), Vector2(1.22, -0.14), Vector2(1.48, -0.10), Vector2(1.46, -0.04), Vector2(0.68, -0.02)], 28, a, {"ellip": Vector2(1.04, 1.0), "wave_amp": 0.11, "wave_freq": 3.0, "wave_phase": 0.4, "ao_bot": 0.82, "u_rep": 3.0})
			om.lathe(X, [Vector2(0.68, -0.08), Vector2(0.66, 0.16), Vector2(0.56, 0.38), Vector2(0.32, 0.50), Vector2(0.0, 0.53)], 22, a, {"cap_bottom": true, "u_rep": 2.0, "top_col": a.lightened(0.08)})
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			om.lathe(X, [Vector2(0.70, -0.02), Vector2(0.69, 0.14)], 22, b)
			om.petal_flower(Transform3D(_basis_y(Vector3(0.65, 0.55, 0.52)), Vector3(0.56, 0.12, 0.44)), 0.24, 5, b, Color(1.0, 0.9, 0.35), Color(0.35, 0.68, 0.32))

		"pirate_hat":
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, a.lightened(0.1))
			om.lathe(X, [Vector2(0.66, -0.08), Vector2(0.68, 0.10), Vector2(0.56, 0.34), Vector2(0.28, 0.48), Vector2(0.0, 0.50)], 22, a, {"ellip": Vector2(0.95, 0.86), "cap_bottom": true, "ao_bot": 0.80})
			for side: float in [1.0, -1.0]:
				var b_grid: Array = []
				var nu := 16
				for r_i in 5:
					var v := float(r_i) / 4.0
					var row := PackedVector3Array()
					for c_i in nu:
						var u := lerpf(-1.0, 1.0, float(c_i) / (nu - 1))
						var y_bot := -0.08 + 0.36 * u * u
						var y_top := y_bot + (0.76 * (1.0 - 0.82 * u * u) + 0.08)
						row.append(Vector3(u * 1.26, lerpf(y_bot, y_top, v), side * (0.42 - 0.36 * u * u + 0.14 * v * (1.0 - u * u))))
					b_grid.append(row)
				om.set_style(M.VELVET_FELT, P.NONE, 7.0, a)
				om.wing_sheet(b_grid, a.lightened(0.04 if side > 0.0 else 0.0), a.darkened(0.06), true, 0.055, 0.82)
				var rim_pts := PackedVector3Array()
				for c_i in nu:
					var u := lerpf(-1.0, 1.0, float(c_i) / (nu - 1))
					var y_top := (-0.08 + 0.36 * u * u) + (0.76 * (1.0 - 0.82 * u * u) + 0.09)
					rim_pts.append(Vector3(u * 1.27, y_top, side * (0.42 - 0.36 * u * u + 0.15 * (1.0 - u * u))))
				om.set_style(M.METAL, P.NONE, 8.0, gold, 0.08)
				om.tube_path(rim_pts, _const_radii(nu, 0.042), 8, gold)
			var emb_z := 0.52
			var ivory := Color(0.98, 0.96, 0.90)
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, ivory)
			for s_bone: float in [-1.0, 1.0]:
				om.tube_path(PackedVector3Array([Vector3(-0.22, 0.24 - s_bone * 0.12, emb_z), Vector3(0.22, 0.24 + s_bone * 0.12, emb_z)]), PackedFloat32Array([0.026, 0.026]), 6, ivory)
			om.ellipsoid(X.translated(Vector3(0.0, 0.30, emb_z + 0.03)), Vector3(0.14, 0.14, 0.07), ivory, 6, 12)
			om.rounded_box(X.translated(Vector3(0.0, 0.19, emb_z + 0.02)), Vector3(0.13, 0.08, 0.06), 0.025, ivory)
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color(0.08, 0.08, 0.10))
			for sx: float in [-1.0, 1.0]:
				om.ellipsoid(X.translated(Vector3(sx * 0.048, 0.30, emb_z + 0.09)), Vector3(0.032, 0.034, 0.02), Color(0.08, 0.08, 0.10), 4, 8)
			om.set_style(M.FEATHER_HORN, P.NONE, 6.0, b.lightened(0.25))
			var pl_grid: Array = []
			for r_i in 8:
				var v := float(r_i) / 7.0
				var row := PackedVector3Array()
				var fw := 0.16 * sin(v * PI * 0.92 + 0.15)
				for c_i in 5:
					var u := lerpf(-1.0, 1.0, float(c_i) / 4.0)
					row.append(Vector3(0.62 + v * 0.55 + sin(v * PI) * 0.12 + u * fw * 0.4, 0.28 + v * 0.62 - v * v * 0.24 + u * fw * 0.2, -0.05 - v * 0.35 + u * fw))
				pl_grid.append(row)
			om.wing_sheet(pl_grid, b, b.lightened(0.25), true, 0.016, 0.90)

		"wizard_hat", "witch_hat":
			var is_wiz := shape == "wizard_hat"
			var brim_r := 1.10 if is_wiz else 1.28
			om.set_style(M.VELVET_FELT, P.STARS_MOONS if is_wiz else P.STITCHING, 4.5, b, 0.55 if is_wiz else 0.0, 0.9)
			om.lathe(X, [Vector2(0.56, -0.06), Vector2(brim_r * 0.78, -0.09), Vector2(brim_r, -0.04), Vector2(brim_r * 0.96, 0.02), Vector2(0.60, 0.03)], 26, a, {"wave_amp": 0.07, "wave_freq": 3.0, "wave_phase": 0.5, "ao_bot": 0.80, "u_rep": 2.0})
			var bend := Vector2(0.34, -0.18) if is_wiz else Vector2(0.52, -0.22)
			om.lathe(X, [Vector2(0.60, -0.02), Vector2(0.52, 0.34), Vector2(0.38, 0.74), Vector2(0.22, 1.18), Vector2(0.08, 1.56), Vector2(0.0, 1.72)], 22, a, {"bend": bend, "cap_bottom": true, "u_rep": 2.0, "top_col": a.lightened(0.10)})
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			om.lathe(X, [Vector2(0.61, 0.02), Vector2(0.57, 0.20)], 22, b)
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.15)
			om.rounded_box(X.translated(Vector3(0.0, 0.11, 0.60)), Vector3(0.24, 0.20, 0.06), 0.02, gold)
			if is_wiz:
				om.set_style(M.METAL, P.NONE, 6.0, b, 0.35)
				for k in 4:
					var ang := TAU * float(k) / 4.0 + 0.4
					var t := 0.25 + float(k) * 0.18
					var rr := lerpf(0.52, 0.18, t)
					var sp := Vector3(cos(ang) * rr + bend.x * t * t, 0.28 + t * 1.15, sin(ang) * rr + bend.y * t * t)
					om.star3d(Transform3D(Basis(Vector3.UP, -ang + PI * 0.5), sp), 0.11, 0.048, 0.035, 5, gold)

		"crown":
			var cr := clampf(float(p.ear_gap) * 1.08, 0.44, 0.58)
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, Color(0.58, 0.08, 0.18))
			om.lathe(X, [Vector2(cr * 0.90, -0.02), Vector2(cr * 0.86, 0.18), Vector2(cr * 0.52, 0.32), Vector2(0.0, 0.36)], 18, Color(0.58, 0.08, 0.18), {"cap_bottom": true})
			om.set_style(M.METAL, P.GOLD_TRIM, 6.0, a.lightened(0.25), 0.12)
			om.lathe(X, [Vector2(cr * 0.96, -0.04), Vector2(cr * 1.0, 0.04), Vector2(cr * 1.04, 0.24), Vector2(cr * 0.96, 0.24), Vector2(cr * 0.92, -0.04)], 24, a)
			om.set_style(M.METAL, P.NONE, 6.0, a.lightened(0.18), 0.12)
			om.torus(X.translated(Vector3(0.0, -0.02, 0.0)), cr * 0.99, 0.036, 24, 8, a.lightened(0.12))
			om.torus(X.translated(Vector3(0.0, 0.23, 0.0)), cr * 1.03, 0.030, 24, 8, a.lightened(0.12))
			for k in 6:
				var ang := TAU * float(k) / 6.0 + PI * 0.5
				var p_base := Vector3(cos(ang) * cr * 1.02, 0.22, sin(ang) * cr * 1.02)
				var spire_h := 0.44 if (k % 2 == 0) else 0.32
				om.set_style(M.METAL, P.NONE, 6.0, a, 0.12)
				om.lathe(Transform3D(Basis.IDENTITY, p_base), [Vector2(0.12, 0.0), Vector2(0.075, spire_h * 0.55), Vector2(0.02, spire_h)], 6, a)
				om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.22)
				om.ellipsoid(X.translated(p_base + Vector3(0.0, spire_h + 0.045, 0.0)), Vector3(0.068, 0.068, 0.068), b, 6, 10)
				var g_pos := Vector3(cos(ang) * (cr * 1.05), 0.10, sin(ang) * (cr * 1.05))
				om.gem(Transform3D(_basis_y(Vector3(cos(ang), 0.0, sin(ang))), g_pos), 0.085 if k == 0 else 0.065, 0.055, 6, Color(0.92, 0.16, 0.34) if (k % 2 == 0) else Color(0.28, 0.62, 1.0))

		"tiara":
			var tr := clampf(hrx * 0.72, 0.62, 0.85)
			om.set_style(M.METAL, P.NONE, 6.0, a.lightened(0.2), 0.15)
			om.torus(X.translated(Vector3(0.0, -0.06, 0.06)), tr, 0.032, 22, 8, a, 0.18, PI - 0.18, Vector3(1.0, 1.0, 0.85))
			for k in 5:
				var u := lerpf(-1.0, 1.0, float(k) / 4.0)
				var ang := PI * 0.5 + u * 0.92
				var peak_h := 0.36 * (1.0 - 0.55 * u * u)
				var p_b := Vector3(cos(ang) * tr, -0.04, 0.06 + sin(ang) * tr * 0.85)
				var out_n := Vector3(cos(ang), 0.0, sin(ang)).normalized()
				om.set_style(M.METAL, P.NONE, 6.0, a, 0.15)
				om.tube_path(PackedVector3Array([p_b - out_n.cross(Vector3.UP) * 0.11, p_b + Vector3(0.0, peak_h, 0.0) + out_n * 0.02, p_b + out_n.cross(Vector3.UP) * 0.11]), PackedFloat32Array([0.024, 0.030, 0.024]), 7, a)
				om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.30)
				if k == 2:
					om.gem(Transform3D(_basis_y(out_n), p_b + Vector3(0.0, peak_h * 0.62, 0.04)), 0.12, 0.07, 8, Color(0.65, 0.88, 1.0))
					om.ellipsoid(X.translated(p_b + Vector3(0.0, peak_h + 0.05, 0.02)), Vector3(0.06, 0.06, 0.06), b, 6, 10)
				else:
					om.ellipsoid(X.translated(p_b + Vector3(0.0, peak_h + 0.03, 0.02)), Vector3(0.048, 0.048, 0.048), b, 5, 8)

		"bunny_ears":
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, a)
			if not icon:
				om.torus(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, -0.62, -0.02)), hrx * 0.88, 0.055, 22, 8, a, 0.25, PI - 0.25, Vector3(1.0, 1.0, 0.65 / (hrx * 0.88)))
			for sx: float in [-1.0, 1.0]:
				var flop := 0.38 if sx > 0.0 else 0.06
				var e_grid: Array = []
				var inner_grid: Array = []
				for r_i in 9:
					var v := float(r_i) / 8.0
					var w := 0.22 * sin(v * PI * 0.88 + 0.18)
					var cx := sx * (0.28 + 0.16 * v + flop * v * v * 0.35)
					var cy := 0.02 + v * 1.18 - flop * maxf(0.0, v - 0.45) * maxf(0.0, v - 0.45) * 1.8
					var cz := -0.04 + flop * maxf(0.0, v - 0.4) * 0.48
					var row_o := PackedVector3Array()
					var row_i := PackedVector3Array()
					for c_i in 7:
						var u := lerpf(-1.0, 1.0, float(c_i) / 6.0)
						var cup := (1.0 - u * u) * 0.045
						row_o.append(Vector3(cx + u * w, cy, cz - cup))
						row_i.append(Vector3(cx + u * w * 0.62, cy, cz + 0.022 - cup * 0.5))
					e_grid.append(row_o)
					inner_grid.append(row_i)
				om.set_style(M.PLUSH_FUR, P.NONE, 7.0, a)
				om.wing_sheet(e_grid, a, a.lightened(0.08), true, 0.075, 0.88)
				om.set_style(M.VELVET_FELT, P.NONE, 6.0, b)
				om.wing_sheet(inner_grid, b, b.lightened(0.1), true, 0.022, 0.92)
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			om.ellipsoid(X.translated(Vector3(-0.12, 0.04, 0.06)), Vector3(0.12, 0.08, 0.05), b, 5, 8)
			om.ellipsoid(X.translated(Vector3(0.12, 0.04, 0.06)), Vector3(0.12, 0.08, 0.05), b, 5, 8)
			om.ellipsoid(X.translated(Vector3(0.0, 0.04, 0.08)), Vector3(0.06, 0.06, 0.05), a, 4, 8)

		"antlers":
			var is_neon := str(item.get("id", "")) != "antlers_peach"
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, a.darkened(0.25))
			if not icon:
				om.torus(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, -0.64, -0.02)), hrx * 0.86, 0.048, 22, 8, a.darkened(0.25), 0.30, PI - 0.30, Vector3(1.0, 1.0, 0.66 / (hrx * 0.86)))
			for sx: float in [-1.0, 1.0]:
				var main_pts := PackedVector3Array([Vector3(sx * 0.30, 0.0, -0.04), Vector3(sx * 0.48, 0.28, -0.06), Vector3(sx * 0.72, 0.62, 0.02), Vector3(sx * 0.84, 0.98, 0.14)])
				om.set_style(M.FEATHER_HORN, P.NONE, 6.0, a.lightened(0.2), 0.35 if is_neon else 0.0)
				om.tube_path(main_pts, PackedFloat32Array([0.082, 0.068, 0.052, 0.024]), 8, a)
				var tines := [
					[main_pts[1], main_pts[1] + Vector3(sx * 0.12, 0.24, 0.22)],
					[main_pts[2], main_pts[2] + Vector3(sx * 0.30, 0.28, 0.04)],
					[main_pts[2].lerp(main_pts[3], 0.5), main_pts[3] + Vector3(-sx * 0.14, 0.18, 0.08)],
				]
				for t_pair in tines:
					var p0: Vector3 = t_pair[0]
					var p1: Vector3 = t_pair[1]
					om.tube_path(PackedVector3Array([p0, p0.lerp(p1, 0.5) + Vector3(0.0, 0.06, 0.04), p1]), PackedFloat32Array([0.048, 0.034, 0.016]), 6, a.lightened(0.08))
					if is_neon:
						om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.75)
						om.ellipsoid(X.translated(p1), Vector3(0.045, 0.045, 0.045), b, 5, 8)
						om.set_style(M.FEATHER_HORN, P.NONE, 6.0, a.lightened(0.2), 0.35)
				if is_neon:
					om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.85)
					om.ellipsoid(X.translated(main_pts[3]), Vector3(0.06, 0.06, 0.06), b, 5, 8)

		"halo":
			var hy := maxf(float(p.ear_top) + 0.34, 0.68)
			om.set_style(M.METAL, P.NONE, 6.0, a.lightened(0.25), 0.65)
			om.torus(X.translated(Vector3(0.0, hy, -0.02)), 0.58, 0.055, 28, 10, a)
			om.set_style(T.HALO_AURA, P.NONE, 4.0, b, 0.8, 0.0, true)
			om.torus(X.translated(Vector3(0.0, hy, -0.02)), 0.58, 0.12, 24, 8, a.lightened(0.3))
			om.set_style(M.METAL, P.NONE, 6.0, b, 0.75)
			for k in 6:
				var ang := TAU * float(k) / 6.0
				om.star3d(Transform3D(Basis(Vector3.UP, -ang + PI * 0.5), Vector3(cos(ang) * 0.72, hy + 0.04 * sin(float(k) * 2.1), -0.02 + sin(ang) * 0.72)), 0.075, 0.032, 0.025, 5, b)

		"propeller":
			om.set_style(M.CLOTH, P.STITCHING, 6.0, b)
			om.lathe(X, [Vector2(0.84, -0.26), Vector2(0.86, -0.10), Vector2(0.76, 0.12), Vector2(0.52, 0.28), Vector2(0.22, 0.38), Vector2(0.0, 0.40)], 24, a, {"ellip": ellip, "ear_cutouts": ear_cut, "cap_bottom": true, "u_rep": 2.0})
			om.set_style(M.CLOTH, P.NONE, 8.0, b)
			om.lathe(X, [Vector2(0.86, -0.27), Vector2(0.87, -0.16)], 24, b, {"ellip": ellip, "ear_cutouts": ear_cut})
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b)
			om.ellipsoid(X.translated(Vector3(0.0, 0.42, 0.0)), Vector3(0.14, 0.09, 0.14), b, 6, 12)
			om.set_style(M.METAL, P.NONE, 6.0, Color(0.85, 0.88, 0.92))
			om.lathe(X, [Vector2(0.038, 0.46), Vector2(0.034, 0.66)], 10, Color(0.82, 0.85, 0.90), {"cap_top": true})
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b)
			for k in 2:
				var by := Basis(Vector3.UP, float(k) * PI + 0.35) * Basis(Vector3.RIGHT, 0.22)
				om.ellipsoid(Transform3D(by, by * Vector3(0.34, 0.0, 0.0) + Vector3(0.0, 0.62, 0.0)), Vector3(0.34, 0.028, 0.105), b if k == 0 else a.lightened(0.25), 5, 10)
			om.ellipsoid(X.translated(Vector3(0.0, 0.65, 0.0)), Vector3(0.075, 0.06, 0.075), Color(0.95, 0.25, 0.28), 5, 10)

		"viking":
			om.set_style(M.METAL, P.NONE, 7.0, a.lightened(0.2))
			om.lathe(X, [Vector2(0.85, -0.26), Vector2(0.86, -0.06), Vector2(0.78, 0.18), Vector2(0.56, 0.42), Vector2(0.24, 0.56), Vector2(0.0, 0.60)], 24, a, {"ellip": ellip, "ear_cutouts": ear_cut, "cap_bottom": true, "ao_bot": 0.82})
			om.set_style(M.METAL, P.GOLD_TRIM, 7.0, b, 0.06)
			om.lathe(X, [Vector2(0.88, -0.28), Vector2(0.89, -0.13)], 24, b, {"ellip": ellip, "ear_cutouts": ear_cut})
			for k in 10:
				var ang := TAU * float(k) / 10.0
				om.ellipsoid(X.translated(Vector3(cos(ang) * 0.89 * ellip.x, -0.20, sin(ang) * 0.89 * ellip.y)), Vector3(0.038, 0.038, 0.038), b.lightened(0.2), 4, 6)
			var ivory := Color(0.98, 0.94, 0.84)
			for sx: float in [-1.0, 1.0]:
				var h_pts := PackedVector3Array([Vector3(sx * 0.70 * ellip.x, 0.02, 0.02), Vector3(sx * 1.05 * ellip.x, 0.16, 0.10), Vector3(sx * 1.24 * ellip.x, 0.48, 0.24), Vector3(sx * 1.12 * ellip.x, 0.84, 0.34)])
				om.set_style(M.METAL, P.NONE, 6.0, b)
				om.tube_path(PackedVector3Array([h_pts[0], h_pts[0].lerp(h_pts[1], 0.35)]), PackedFloat32Array([0.165, 0.155]), 10, b)
				om.set_style(M.FEATHER_HORN, P.NONE, 7.0, Color(0.35, 0.28, 0.22))
				om.tube_path(h_pts, PackedFloat32Array([0.145, 0.115, 0.072, 0.015]), 10, ivory)

		"headphones":
			var arch_r := hrx * 0.96 + 0.06
			var cup_y := -0.64
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, a)
			om.torus(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, cup_y, 0.0)), arch_r, 0.072, 26, 10, a, 0.12, PI - 0.12, Vector3(1.0, 0.82, 0.73 / arch_r))
			om.set_style(M.LEATHER, P.NONE, 7.0, b)
			om.torus(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, cup_y, 0.0)), arch_r - 0.045, 0.048, 22, 8, b, 0.35, PI - 0.35, Vector3(1.0, 0.78, 0.69 / (arch_r - 0.045)))
			for sx: float in [-1.0, 1.0]:
				var cup_c := Vector3(sx * (arch_r + 0.02), cup_y, 0.0)
				om.set_style(M.METAL, P.NONE, 6.0, Color(0.84, 0.86, 0.90))
				om.tube_path(PackedVector3Array([cup_c + Vector3(0.0, 0.24, 0.0), cup_c + Vector3(0.0, 0.04, 0.0)]), PackedFloat32Array([0.036, 0.036]), 8, Color(0.84, 0.86, 0.90))
				om.set_style(M.LEATHER, P.NONE, 7.0, b)
				om.torus(Transform3D(Basis(Vector3.BACK, PI * 0.5), cup_c - Vector3(sx * 0.04, 0.0, 0.0)), 0.24, 0.085, 18, 10, b.darkened(0.08))
				om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, a)
				om.ellipsoid(X.translated(cup_c + Vector3(sx * 0.07, 0.0, 0.0)), Vector3(0.11, 0.28, 0.28), a, 8, 16)
				om.set_style(M.METAL, P.NONE, 6.0, b, 0.1)
				om.torus(Transform3D(Basis(Vector3.BACK, PI * 0.5), cup_c + Vector3(sx * 0.14, 0.0, 0.0)), 0.16, 0.025, 16, 6, b)

		"santa_hat":
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, a.lightened(0.08))
			var s_bend := Vector2(0.68, -0.12)
			om.lathe(X, [Vector2(0.76, -0.14), Vector2(0.72, 0.16), Vector2(0.54, 0.52), Vector2(0.32, 0.86), Vector2(0.12, 1.12), Vector2(0.0, 1.22)], 22, a, {"ellip": Vector2(hrx * 0.84, hrz * 0.84), "bend": s_bend, "cap_bottom": true})
			om.set_style(M.PLUSH_FUR, P.NONE, 8.0, b)
			om.lathe(X, [Vector2(0.74, -0.28), Vector2(0.86, -0.24), Vector2(0.88, -0.12), Vector2(0.84, 0.0), Vector2(0.72, 0.02)], 24, b, {"ellip": Vector2(hrx * 0.86, hrz * 0.86), "ear_cutouts": ear_cut, "ao_bot": 0.86})
			om.ellipsoid(X.translated(Vector3(s_bend.x + 0.04, 1.16, s_bend.y)), Vector3(0.22, 0.21, 0.22), b, 8, 14, 0.15, 3.1)

		# --- NEW HATS (11 fun shapes!) -----------------------------------
		"pumpkin_hat":
			# Plump 8-lobed carved Halloween Jack-o'-Lantern perched cleanly on crown with glowing face & curly vine!
			var pr := clampf(gap_r * 1.18, 0.48, 0.68)
			om.set_style(M.CLOTH, P.NONE, 6.0, a.darkened(0.16))
			for k in 8:
				var ang := TAU * float(k) / 8.0
				var lobe_c := Vector3(cos(ang) * pr * 0.42, 0.34, sin(ang) * pr * 0.42)
				om.ellipsoid(Transform3D(Basis(Vector3.UP, -ang), lobe_c), Vector3(pr * 0.54, 0.42, pr * 0.48), a if k % 2 == 0 else a.darkened(0.05), 8, 12, 0.0, 0.0, 0.80)
			# Leafy green collar base + curly pumpkin vine stem + sculpted leaf!
			om.set_style(M.CLOTH, P.NONE, 7.0, b)
			om.lathe(X, [Vector2(pr * 0.88, -0.06), Vector2(pr * 1.05, 0.02), Vector2(pr * 0.84, 0.06)], 18, b, {"wave_amp": 0.06, "wave_freq": 6.0})
			var stem_pts := PackedVector3Array([Vector3(0.0, 0.72, 0.0), Vector3(0.06, 0.90, -0.02), Vector3(0.18, 1.02, -0.06), Vector3(0.26, 0.96, -0.02)])
			om.tube_path(stem_pts, PackedFloat32Array([0.095, 0.068, 0.048, 0.026]), 8, b.darkened(0.1))
			om.ellipsoid(Transform3D(Basis(Vector3.BACK, -0.35), Vector3(-0.22, 0.78, 0.14)), Vector3(0.22, 0.045, 0.14), b.lightened(0.08), 5, 10)
			# Warm glowing carved Jack-o'-Lantern eyes & smiling grin!
			var glow_y := Color(1.0, 0.86, 0.22)
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, glow_y, 1.15)
			for sx: float in [-1.0, 1.0]:
				om.star3d(X.translated(Vector3(sx * pr * 0.38, 0.44, pr * 0.86)), 0.11, 0.055, 0.04, 3, glow_y)
			for k in 5:
				var u := lerpf(-1.0, 1.0, float(k) / 4.0)
				om.rounded_box(X.translated(Vector3(u * pr * 0.44, 0.24 + 0.05 * u * u, pr * (0.88 - 0.12 * u * u))), Vector3(0.10, 0.075, 0.04), 0.015, glow_y)

		"ghost_hood":
			# Adorable spooky draped ghost topper perched on crown with wavy ruffled hem & cute dark eyes!
			var gr := clampf(gap_r * 1.15, 0.48, 0.66)
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, a.lightened(0.15))
			var g_prof := [
				Vector2(gr * 1.18, -0.06), Vector2(gr * 1.02, 0.16), Vector2(gr * 0.86, 0.48),
				Vector2(gr * 0.68, 0.76), Vector2(gr * 0.36, 0.94), Vector2(0.0, 1.00),
			]
			om.lathe(X, g_prof, 24, a.lightened(0.12), {"wave_amp": 0.12, "wave_freq": 6.0, "cap_bottom": true, "bend": Vector2(0.12, -0.08)})
			# Cute glossy black oval ghost eyes & tiny rosy cheeks!
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color(0.08, 0.08, 0.12))
			for sx: float in [-1.0, 1.0]:
				om.ellipsoid(X.translated(Vector3(sx * gr * 0.32, 0.56, gr * 0.80)), Vector3(0.075, 0.11, 0.045), Color(0.08, 0.08, 0.12), 5, 10)
				om.set_style(M.VELVET_FELT, P.NONE, 6.0, Color(1.0, 0.55, 0.70))
				om.ellipsoid(X.translated(Vector3(sx * gr * 0.52, 0.44, gr * 0.76)), Vector3(0.07, 0.045, 0.03), Color(1.0, 0.55, 0.70), 4, 8)
				om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color(0.08, 0.08, 0.12))

		"devil_horns":
			# Sleek velvet headband with twin glossy curving imp horns & tiny scalloped bat-wing ear accents!
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, a.darkened(0.25))
			if not icon:
				om.torus(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, -0.62, -0.02)), hrx * 0.86, 0.048, 22, 8, a.darkened(0.25), 0.28, PI - 0.28, Vector3(1.0, 1.0, 0.66 / (hrx * 0.86)))
			for sx: float in [-1.0, 1.0]:
				var h_pts := PackedVector3Array([
					Vector3(sx * 0.28, -0.02, 0.04),
					Vector3(sx * 0.42, 0.24, 0.10),
					Vector3(sx * 0.48, 0.54, 0.06),
					Vector3(sx * 0.36, 0.78, -0.04),
				])
				om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b, 0.10)
				om.tube_path(h_pts, PackedFloat32Array([0.135, 0.105, 0.062, 0.014]), 10, a)
				om.set_style(M.METAL, P.NONE, 6.0, b, 0.10)
				om.torus(Transform3D(Basis.IDENTITY, Vector3(sx * 0.30, 0.03, 0.05)), 0.138, 0.026, 14, 6, b)

		"easter_bonnet":
			# Pastel woven spring Easter bonnet with satin bow, 3D daisies & 3 speckled pastel Easter eggs!
			om.set_style(M.STRAW, P.NONE, 6.5, b)
			om.lathe(X, [Vector2(0.62, -0.10), Vector2(1.18, -0.06), Vector2(1.36, 0.04), Vector2(1.32, 0.10), Vector2(0.66, 0.0)], 26, a, {"ellip": Vector2(1.05, 1.0), "wave_amp": 0.08, "wave_freq": 4.0, "ao_bot": 0.84})
			om.lathe(X, [Vector2(0.66, -0.06), Vector2(0.64, 0.22), Vector2(0.50, 0.44), Vector2(0.24, 0.54), Vector2(0.0, 0.56)], 22, a, {"cap_bottom": true})
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			om.lathe(X, [Vector2(0.68, 0.0), Vector2(0.67, 0.15)], 22, b)
			# 3 pastel speckled Easter eggs nestled on the front brim + 2 spring daisies!
			var egg_cols := [Color(1.0, 0.72, 0.84), Color(0.68, 0.94, 0.86), Color(1.0, 0.92, 0.56)]
			for k in 3:
				var u := lerpf(-1.0, 1.0, float(k) / 2.0)
				var ang := PI * 0.5 + u * 0.55
				var ep := Vector3(cos(ang) * 0.86, 0.10, sin(ang) * 0.86)
				om.set_style(M.GLOSS_ENAMEL, P.POLKA_DOTS, 7.0, Color.WHITE)
				om.ellipsoid(Transform3D(Basis(Vector3.BACK, u * 0.25), ep), Vector3(0.11, 0.15, 0.11), egg_cols[k], 6, 10)
			for sx: float in [-1.0, 1.0]:
				om.petal_flower(Transform3D(_basis_y(Vector3(sx * 0.5, 0.8, 0.4)), Vector3(sx * 0.82, 0.14, 0.34)), 0.20, 5, b, Color(1.0, 0.88, 0.30), Color(0.36, 0.72, 0.36))

		"frog_hat":
			# Adorable knitted frog bucket hat with ear cutouts, big googly 3D frog eyes on top & rosy cheeks!
			om.set_style(M.KNIT, P.NONE, 7.5, a.darkened(0.12))
			om.lathe(X, [Vector2(0.98, -0.32), Vector2(0.92, -0.22), Vector2(0.84, -0.14), Vector2(0.80, 0.12), Vector2(0.62, 0.34), Vector2(0.28, 0.44), Vector2(0.0, 0.46)], 24, a, {"ellip": ellip, "ear_cutouts": ear_cut, "cap_bottom": true, "u_rep": 2.0})
			for sx: float in [-1.0, 1.0]:
				var ec := Vector3(sx * 0.36, 0.48, 0.24)
				om.set_style(M.KNIT, P.NONE, 8.0, a)
				om.ellipsoid(X.translated(ec), Vector3(0.21, 0.21, 0.19), a, 7, 12)
				om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color.WHITE)
				om.ellipsoid(X.translated(ec + Vector3(0.0, 0.02, 0.13)), Vector3(0.14, 0.14, 0.08), Color(0.98, 0.99, 1.0), 6, 10)
				om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color(0.08, 0.08, 0.10))
				om.ellipsoid(X.translated(ec + Vector3(0.0, 0.02, 0.19)), Vector3(0.075, 0.085, 0.04), Color(0.08, 0.08, 0.10), 5, 8)
				# Rosy pink frog cheek dots on brim.
				om.set_style(M.VELVET_FELT, P.NONE, 6.0, Color(1.0, 0.56, 0.68))
				om.ellipsoid(X.translated(Vector3(sx * 0.48, -0.14, 0.78 * ellip.y)), Vector3(0.10, 0.06, 0.04), Color(1.0, 0.56, 0.68), 4, 8)

		"mushroom_hat":
			# Whimsical storybook Amanita toadstool cap with big cream polka dots & pleated gills underneath!
			om.set_style(M.VELVET_FELT, P.POLKA_DOTS, 3.2, Color(0.99, 0.97, 0.92))
			om.lathe(X, [
				Vector2(1.24, -0.02), Vector2(1.30, 0.12), Vector2(1.16, 0.36),
				Vector2(0.84, 0.58), Vector2(0.42, 0.70), Vector2(0.0, 0.74),
			], 40, a, {"ellip": Vector2(1.02, 0.98), "u_rep": 2.0, "ao_bot": 0.84})
			# Cream pleated gills underneath + snug stem cap!
			var cream := Color(0.97, 0.93, 0.84)
			om.set_style(M.CLOTH, P.STRIPES, 12.0, cream.darkened(0.14))
			om.lathe(X, [Vector2(0.59, -0.11), Vector2(1.24, -0.02)], 40, cream, {"ellip": Vector2(1.02, 0.98), "cap_bottom": true, "ao_bot": 0.76})
			om.set_style(M.KNIT, P.NONE, 6.0, cream)
			om.lathe(X, [Vector2(0.68, -0.24), Vector2(0.71, -0.19), Vector2(0.63, -0.06)], 28, cream, {"ellip": ellip, "ear_cutouts": ear_cut})
			om.torus(X.translated(Vector3(0.0, -0.016, 0.0)), 1.24, 0.023, 40, 6, cream, 0.0, TAU, Vector3(1.02, 1.0, 0.98))

		"astronaut_helmet":
			# Full translucent clear glass spherical Space Bubble enclosing the cat's whole head + metallic neck ring + antenna!
			var hy_off := -float(p.get("head_ry", 0.96))
			var bub_r := maxf(hrx, hrz) * 1.28 + 0.16
			var center := Vector3(0.0, hy_off * 0.92, 0.04)
			# Crystal-clear glossy glass bubble.
			om.set_style(T.SPACE_BUBBLE, P.NONE, 4.0, b, 0.0, 0.0, true)
			om.ellipsoid(X.translated(center), Vector3(bub_r, bub_r * 0.98, bub_r), a.lerp(Color(0.82, 0.94, 1.0), 0.78), 22, 40, 0.0, 0.0, 1.0)
			# Polished metallic collar ring at the base of the bubble.
			om.set_style(M.METAL, P.NONE, 6.0, b, 0.10)
			om.torus(X.translated(center + Vector3(0.0, -bub_r * 0.72, 0.0)), bub_r * 0.70, 0.10, 24, 10, a)
			om.torus(X.translated(center + Vector3(0.0, -bub_r * 0.66, 0.0)), bub_r * 0.74, 0.045, 24, 8, b)
			# Side comms pod & spring antenna with glowing beacon orb!
			var pod_p := center + Vector3(bub_r * 0.96, 0.04, 0.0)
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b)
			om.ellipsoid(X.translated(pod_p), Vector3(0.12, 0.24, 0.24), b, 6, 12)
			om.set_style(M.METAL, P.NONE, 6.0, a)
			om.tube_path(PackedVector3Array([pod_p + Vector3(0.04, 0.20, 0.0), pod_p + Vector3(0.10, 0.72, -0.04)]), PackedFloat32Array([0.032, 0.020]), 6, a)
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, Color(0.45, 0.98, 1.0), 0.95)
			om.ellipsoid(X.translated(pod_p + Vector3(0.10, 0.76, -0.04)), Vector3(0.085, 0.085, 0.085), Color(0.45, 0.98, 1.0), 6, 10)

		"unicorn_horn":
			# Spiraling pearlescent unicorn horn + floral satin headband + 3 sculpted flowers!
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			if not icon:
				om.torus(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, -0.62, 0.04)), hrx * 0.86, 0.048, 22, 8, b, 0.24, PI - 0.24, Vector3(1.0, 1.0, 0.66 / (hrx * 0.86)))
			# Spiraling iridescent horn pointing forward-up from forehead!
			var h_xf := Transform3D(Basis(Vector3.RIGHT, 0.26), Vector3(0.0, 0.02, 0.22))
			om.set_style(M.GEM_PEARL, P.STRIPES, 10.0, gold, 0.35)
			om.lathe(h_xf, [Vector2(0.18, 0.0), Vector2(0.15, 0.26), Vector2(0.11, 0.58), Vector2(0.06, 0.92), Vector2(0.015, 1.18), Vector2(0.0, 1.24)], 18, a, {"cap_bottom": true, "top_col": gold.lightened(0.2)})
			# Spiral gold ribbon winding up the horn.
			var sp_pts := PackedVector3Array()
			for k in 22:
				var t := float(k) / 21.0
				var ang := t * TAU * 3.0
				var rr := lerpf(0.185, 0.02, t)
				sp_pts.append(h_xf * Vector3(cos(ang) * rr, t * 1.15, sin(ang) * rr))
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.22)
			om.tube_path(sp_pts, _const_radii(22, 0.020), 6, gold)
			# 3 sculpted flowers framing the horn base!
			var fcols := [a, b, Color(1.0, 0.95, 0.65)]
			for k in 3:
				var u := float(k - 1)
				om.petal_flower(Transform3D(_basis_y(Vector3(u * 0.35, 0.85, 0.45)), Vector3(u * 0.26, 0.06, 0.26 - absf(u) * 0.06)), 0.17, 5, fcols[k], gold, Color(0.38, 0.72, 0.42))

		"sushi_hat":
			# Adorable plump nigiri sushi (fluffy white rice + glossy striped salmon slice + dark nori wrap)!
			var rice := Color(0.98, 0.97, 0.94)
			om.set_style(M.PLUSH_FUR, P.NONE, 10.0, rice)
			om.rounded_box(X.translated(Vector3(0.0, 0.14, 0.0)), Vector3(0.74, 0.26, 0.44), 0.11, rice, 2)
			# Glossy curved salmon/tamago topping with diagonal white marbling stripes!
			om.set_style(M.GLOSS_ENAMEL, P.STRIPES, 7.0, Color(1.0, 0.92, 0.88))
			var s_grid: Array = []
			for r_i in 6:
				var v := lerpf(-1.0, 1.0, float(r_i) / 5.0)
				var row := PackedVector3Array()
				for c_i in 9:
					var u := lerpf(-1.0, 1.0, float(c_i) / 8.0)
					row.append(Vector3(u * 0.48, 0.30 - 0.07 * u * u - 0.03 * v * v, v * 0.26))
				s_grid.append(row)
			om.wing_sheet(s_grid, a, a.lightened(0.1), true, 0.095, 0.90)
			# Crisp dark nori seaweed wrap band!
			om.set_style(M.CLOTH, P.NONE, 8.0, Color(0.08, 0.14, 0.10))
			om.rounded_box(X.translated(Vector3(0.0, 0.19, 0.0)), Vector3(0.24, 0.37, 0.54), 0.04, Color(0.09, 0.16, 0.11))

		"ducky_hat":
			# Cheerful glossy rubber ducky perched cozily right on top of the cat's head!
			om.set_style(M.PLUSH_FUR, P.NONE, 7.0, b)
			om.torus(X.translated(Vector3(0.0, -0.02, 0.0)), 0.34, 0.085, 18, 8, b)
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, a)
			# Plump duck body + upturned tail + cute head + side wings!
			om.ellipsoid(X.translated(Vector3(0.0, 0.20, -0.04)), Vector3(0.34, 0.24, 0.42), a, 8, 14)
			om.ellipsoid(Transform3D(Basis(Vector3.RIGHT, -0.55), Vector3(0.0, 0.32, -0.40)), Vector3(0.14, 0.10, 0.18), a, 5, 10)
			om.ellipsoid(X.translated(Vector3(0.0, 0.50, 0.22)), Vector3(0.23, 0.22, 0.23), a, 8, 14)
			for sx: float in [-1.0, 1.0]:
				om.ellipsoid(Transform3D(Basis(Vector3.UP, sx * 0.25), Vector3(sx * 0.34, 0.24, -0.04)), Vector3(0.08, 0.13, 0.22), a.darkened(0.05), 5, 10)
			# Bright orange bill & shiny black eyes!
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color(1.0, 0.48, 0.12))
			om.ellipsoid(X.translated(Vector3(0.0, 0.46, 0.46)), Vector3(0.12, 0.065, 0.13), Color(1.0, 0.48, 0.12), 5, 10)
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color(0.08, 0.08, 0.10))
			for sx: float in [-1.0, 1.0]:
				om.ellipsoid(X.translated(Vector3(sx * 0.13, 0.55, 0.40)), Vector3(0.042, 0.045, 0.03), Color(0.08, 0.08, 0.10), 4, 8)

		"cat_ear_beanie":
			# Chunky knit folded-cuff beanie with cute sculpted knitted kitty-ear corners on top!
			om.set_style(M.KNIT, P.NONE, 7.5, a.darkened(0.12))
			om.lathe(X, [Vector2(0.84, -0.28), Vector2(0.85, -0.06), Vector2(0.74, 0.22), Vector2(0.46, 0.38), Vector2(0.0, 0.42)], 24, a, {"ellip": ellip, "ear_cutouts": ear_cut, "cap_bottom": true, "u_rep": 2.0})
			om.set_style(M.KNIT, P.NONE, 9.0, b)
			om.lathe(X, [Vector2(0.82, -0.32), Vector2(0.92, -0.29), Vector2(0.93, -0.17), Vector2(0.84, -0.12)], 24, b, {"ellip": ellip, "ear_cutouts": ear_cut, "u_rep": 2.4})
			for sx: float in [-1.0, 1.0]:
				var ex := Transform3D(Basis(Vector3.BACK, -sx * 0.28), Vector3(sx * 0.38, 0.28, 0.02))
				om.set_style(M.KNIT, P.NONE, 8.0, a)
				om.lathe(ex, [Vector2(0.22, 0.0), Vector2(0.14, 0.22), Vector2(0.04, 0.40), Vector2(0.0, 0.44)], 10, a, {"ellip": Vector2(1.0, 0.55)})
				om.set_style(M.VELVET_FELT, P.NONE, 6.0, b)
				om.ellipsoid(ex.translated_local(Vector3(0.0, 0.16, 0.07)), Vector3(0.10, 0.13, 0.04), b, 5, 8)

		_:
			om.set_style(M.VELVET_FELT, P.NONE, 6.0, a)
			om.ellipsoid(X, Vector3(0.5, 0.4, 0.5), a)


# ---------------------------------------------------------------------------
# SLOT 2: FACE (13 shapes) — origin strictly ahead of eye_front_z, units = Rh
# ---------------------------------------------------------------------------

static func build_face(om: OutfitMesh, shape: String, a: Color, b: Color, p: Dictionary) -> void:
	var dx: float = float(p.eye_dx)
	var er: float = float(p.eye_r)
	var hrx: float = float(p.head_rx)
	var ear_z: float = float(p.ear_z)
	var curve_r := maxf(hrx * 1.16, 0.95)
	var lens_cx := maxf(dx + 0.023, 0.35)
	var gold := Color(1.0, 0.84, 0.34)

	match shape:
		"round_glasses", "sunglasses", "heart_glasses", "star_glasses", "monocle", "cat_eye_glasses", "pumpkin_shades":
			var is_sun := shape == "sunglasses" or shape == "pumpkin_shades"
			var is_mono := shape == "monocle"
			var is_heart := shape == "heart_glasses"
			var is_star := shape == "star_glasses"
			var is_cat := shape == "cat_eye_glasses"
			var is_pump := shape == "pumpkin_shades"
			var sides: Array[float] = [-1.0, 1.0]
			if is_mono:
				sides = [1.0]

			var max_inner := maxf(lens_cx - 0.045, 0.18)
			var rx_lens: float
			var ry_lens: float
			if is_heart:
				rx_lens = minf(er * 1.22, max_inner / 1.06)
				ry_lens = rx_lens
			elif is_star:
				rx_lens = minf(er * 1.19, max_inner / 1.16)
				ry_lens = rx_lens
			elif is_cat:
				rx_lens = minf(er * 1.22, max_inner)
				ry_lens = rx_lens * 0.82
			elif is_pump:
				rx_lens = minf(er * 1.18, max_inner / 1.06)
				ry_lens = rx_lens * 0.92
			elif is_sun:
				rx_lens = minf(er * 1.14, max_inner)
				ry_lens = rx_lens * 0.86
			else:
				rx_lens = minf(er * 1.18, max_inner)
				ry_lens = rx_lens * 0.96

			var rim_mat := M.METAL if (is_mono or shape == "round_glasses") else M.GLOSS_ENAMEL
			var rim_r := 0.032 if (shape == "round_glasses" or is_mono) else 0.039
			var y_off := 0.045 if is_heart else 0.01

			for sx in sides:
				var cx := sx * lens_cx
				var n_pts := 40 if (is_star or is_pump) else 36
				var rim_pts := PackedVector3Array()
				var outline_2d: Array[Vector2] = []
				var tilt := sx * 0.10 if is_heart else 0.0
				var ct := cos(tilt)
				var st := sin(tilt)
				for k in n_pts:
					var t := TAU * float(k) / n_pts
					var o: Vector2
					if is_heart:
						o = Vector2(
							pow(sin(t), 3.0) * 16.0,
							13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
						) / 15.0 * rx_lens
					elif is_star:
						var ang := t + PI * 0.5
						var rr := rx_lens * lerpf(0.78, 1.19, pow(0.5 + 0.5 * cos(t * 5.0), 2.2))
						o = Vector2(cos(ang), sin(ang)) * rr
					elif is_cat:
						var ca := cos(t)
						var sa := sin(t)
						var wing := pow(maxf(0.0, ca * sx), 1.8) * maxf(0.0, sa + 0.25)
						o = Vector2(ca * rx_lens * (1.0 + 0.28 * wing), (sa + 0.36 * wing) * ry_lens)
					elif is_pump:
						var ca := cos(t)
						var sa := sin(t)
						var lobe := 1.0 + 0.09 * cos(t * 6.0) - 0.10 * pow(absf(sa), 3.0)
						o = Vector2(ca * rx_lens * lobe, sa * ry_lens * lobe)
					elif is_sun:
						var ca := cos(t)
						var sa := sin(t)
						var sq := pow(absf(ca), 2.4) + pow(absf(sa), 2.4)
						var k_sq := pow(maxf(sq, 1e-4), -1.0 / 2.4)
						var cat_lift := 0.14 * maxf(0.0, ca * sx) * maxf(0.0, sa)
						o = Vector2(ca * k_sq * rx_lens, (sa * k_sq + cat_lift) * ry_lens)
					else:
						o = Vector2(cos(t) * rx_lens, sin(t) * ry_lens)
					var rot_o := Vector2(o.x * ct - o.y * st, o.x * st + o.y * ct)
					outline_2d.append(rot_o)
					rim_pts.append(_face_wrap(cx + rot_o.x, y_off + rot_o.y, 0.02, curve_r))

				om.set_style(rim_mat, P.NONE, 6.0, b, 0.06 if rim_mat == M.METAL else 0.0)
				om.tube_path(rim_pts, _const_radii(n_pts, rim_r), 8, a, true)

				# Match each point of the rim so even the tips of star lenses are glazed.
				var lens_style := T.SUNGLASSES_LENS if is_sun else T.CLEAR_LENS
				var lens_col := Color(0.22, 0.12, 0.05) if is_pump else (Color(0.10, 0.11, 0.16) if is_sun else a.lerp(Color(0.86, 0.94, 1.0), 0.72))
				om.set_style(lens_style, P.NONE, 4.0, b if is_sun else Color(0.9, 0.96, 1.0), 0.0, 0.0, true)
				var c_center := _face_wrap(cx, y_off, 0.035, curve_r)
				var lens_n := Vector3(cx / curve_r, 0.0, 1.0).normalized()
				var ic := om.add_vertex(c_center, lens_n, Vector2(0.5, 0.5), lens_col, Vector3.RIGHT, 1.0)
				var segs_l := n_pts
				var ring_idx := PackedInt32Array()
				for c_i in segs_l:
					var o2: Vector2 = outline_2d[c_i] * 0.96
					var p_v := _face_wrap(cx + o2.x, y_off + o2.y, 0.016, curve_r)
					var u_p := clampf(o2.x / maxf(rx_lens * 1.15, 0.1) * 0.5 + 0.5, 0.0, 1.0)
					var v_p := clampf(o2.y / maxf(ry_lens * 1.15, 0.1) * 0.5 + 0.5, 0.0, 1.0)
					ring_idx.append(om.add_vertex(p_v, lens_n, Vector2(u_p, v_p), lens_col, Vector3.RIGHT, 1.0))
				for c_i in segs_l:
					om.add_tri(ic, ring_idx[c_i], ring_idx[(c_i + 1) % segs_l], lens_n)

				# Special decorative frame details for cat-eye rhinestones & pumpkin stems!
				if is_cat:
					om.set_style(M.GEM_PEARL, P.NONE, 6.0, Color.WHITE, 0.35)
					for rk in 2:
						var rp := _face_wrap(cx + sx * rx_lens * (0.98 + float(rk) * 0.12), y_off + ry_lens * (0.62 + float(rk) * 0.12), 0.055, curve_r)
						om.ellipsoid(Transform3D(Basis.IDENTITY, rp), Vector3(0.038, 0.038, 0.025), Color(1.0, 0.98, 1.0), 4, 8)
				elif is_pump:
					om.set_style(M.CLOTH, P.NONE, 7.0, b)
					var st_p0 := _face_wrap(cx, y_off + ry_lens * 0.88, 0.03, curve_r)
					var st_p1 := _face_wrap(cx + sx * 0.06, y_off + ry_lens * 1.24, 0.03, curve_r)
					om.tube_path(PackedVector3Array([st_p0, st_p1]), PackedFloat32Array([0.040, 0.024]), 6, b)

				if is_mono:
					om.set_style(M.METAL, P.NONE, 6.0, b, 0.12)
					om.ellipsoid(Transform3D(Basis.IDENTITY, _face_wrap(cx, y_off + ry_lens + 0.04, 0.03, curve_r)), Vector3(0.055, 0.045, 0.04), b, 5, 8)
					var ch_pts := PackedVector3Array()
					var ch_start := _face_wrap(cx + rx_lens, y_off - 0.04, 0.02, curve_r)
					for k in 10:
						var t := float(k) / 9.0
						ch_pts.append(Vector3(lerpf(ch_start.x, hrx + 0.06, pow(t, 0.65)), ch_start.y - t * 0.95 - sin(t * PI) * 0.12, lerpf(ch_start.z, -0.58, t * t)))
					om.tube_path(ch_pts, _const_radii(10, 0.016), 6, b)
				else:
					var outer_x := cx + sx * (rx_lens * (1.02 if is_star else 0.98))
					var hinge := _face_wrap(outer_x, y_off + 0.035, 0.015, curve_r)
					om.set_style(M.METAL, P.NONE, 6.0, gold, 0.08)
					om.rounded_box(Transform3D(Basis.IDENTITY, hinge), Vector3(0.062, 0.055, 0.048), 0.016, gold if is_sun else b)
					var temple_x := sx * maxf(hrx + 0.018, absf(outer_x) + 0.015)
					var arm_pts := PackedVector3Array([
						hinge,
						Vector3(lerpf(hinge.x, temple_x, 0.72), hinge.y + 0.015, lerpf(hinge.z, ear_z * 0.25, 0.55)),
						Vector3(temple_x, hinge.y + 0.02, ear_z * 0.55),
						Vector3(temple_x * 0.98, hinge.y + 0.02, ear_z * 0.85),
						Vector3(temple_x * 0.94, hinge.y - 0.02, ear_z * 1.06),
						Vector3(temple_x * 0.88, hinge.y - 0.18, ear_z * 1.18),
					])
					om.set_style(rim_mat, P.NONE, 6.0, b)
					om.tube_path(arm_pts, PackedFloat32Array([0.030, 0.028, 0.027, 0.026, 0.024, 0.019]), 7, a)

			if not is_mono:
				var inner_x := maxf(lens_cx - rx_lens * (1.02 if is_heart else 0.98), 0.045)
				var b_pts := PackedVector3Array([
					_face_wrap(-inner_x, y_off + 0.04, 0.02, curve_r),
					_face_wrap(-inner_x * 0.45, y_off + 0.11, 0.045, curve_r),
					_face_wrap(0.0, y_off + 0.13, 0.055, curve_r),
					_face_wrap(inner_x * 0.45, y_off + 0.11, 0.045, curve_r),
					_face_wrap(inner_x, y_off + 0.04, 0.02, curve_r),
				])
				om.set_style(rim_mat, P.NONE, 6.0, b, 0.06 if rim_mat == M.METAL else 0.0)
				om.tube_path(b_pts, _const_radii(5, rim_r * 0.88), 7, a)

		"eye_patch":
			var cx := dx + 0.02
			var pr := er * 1.24
			om.set_style(M.LEATHER, P.STITCHING, 6.0, a.lightened(0.32))
			var p_grid: Array = []
			for r_i in 7:
				var frac := float(r_i) / 6.0
				var row := PackedVector3Array()
				for c_i in 17:
					var ang := TAU * float(c_i) / 16.0
					var w_mod := 1.0 + 0.14 * sin(ang)
					row.append(_face_wrap(cx + cos(ang) * pr * w_mod * frac, sin(ang) * pr * 0.94 * frac, 0.03 + (1.0 - frac * frac) * 0.08, curve_r))
				p_grid.append(row)
			om.wing_sheet(p_grid, a, a.darkened(0.1), true, 0.042, 0.86)
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.12)
			for s_pt in [Vector2(-0.78, 0.56), Vector2(0.84, 0.18)]:
				om.ellipsoid(Transform3D(Basis.IDENTITY, _face_wrap(cx + (s_pt as Vector2).x * pr, (s_pt as Vector2).y * pr, 0.075, curve_r)), Vector3(0.042, 0.042, 0.03), gold, 5, 8)
			om.set_style(M.LEATHER, P.STITCHING, 8.0, a.lightened(0.25))
			var strap := _skull_strap_pts(p, -0.48, 0.22, 0.0, TAU, 36, 0.045)
			om.ribbon_path(strap.pts, strap.nrms, _const_radii(37, 0.075), 0.026, a.lightened(0.06), true)

		"goggles":
			var max_inner := maxf(lens_cx - 0.055, 0.20)
			var gr := minf(er * 1.22, max_inner)
			for sx: float in [-1.0, 1.0]:
				var cx := sx * lens_cx
				var c_pt := _face_wrap(cx, 0.02, 0.04, curve_r)
				var face_out := Vector3(cx / curve_r, 0.0, 1.0).normalized()
				var cup_xf := Transform3D(_basis_y(face_out), c_pt)
				om.set_style(M.LEATHER, P.NONE, 7.0, b)
				om.torus(cup_xf.translated_local(Vector3(0.0, -0.06, 0.0)), gr * 1.04, 0.065, 22, 8, b.darkened(0.18))
				om.set_style(M.METAL, P.NONE, 6.0, a.lightened(0.15), 0.08)
				om.lathe(cup_xf, [Vector2(gr * 1.05, -0.04), Vector2(gr * 1.05, 0.14), Vector2(gr * 0.92, 0.16), Vector2(gr * 0.88, 0.10), Vector2(gr * 0.90, -0.04)], 22, a)
				om.set_style(T.CLEAR_LENS, P.NONE, 4.0, Color(0.85, 0.95, 1.0), 0.0, 0.0, true)
				var gl_n := (cup_xf.basis * Vector3.UP).normalized()
				var gl_c := om.add_vertex(cup_xf * Vector3(0.0, 0.13, 0.0), gl_n, Vector2(0.5, 0.5), Color(0.75, 0.92, 1.0), cup_xf.basis * Vector3.RIGHT, 1.0)
				var gl_ring := PackedInt32Array()
				for c_i in 18:
					var ang := TAU * float(c_i) / 18.0
					gl_ring.append(om.add_vertex(cup_xf * Vector3(cos(ang) * gr * 0.90, 0.11, sin(ang) * gr * 0.90), gl_n, Vector2(cos(ang) * 0.5 + 0.5, sin(ang) * 0.5 + 0.5), Color(0.75, 0.92, 1.0), cup_xf.basis * Vector3.RIGHT, 1.0))
				for c_i in 18:
					om.add_tri(gl_c, gl_ring[c_i], gl_ring[(c_i + 1) % 18], gl_n)
			om.set_style(M.LEATHER, P.STITCHING, 6.0, a)
			om.ribbon_path(PackedVector3Array([_face_wrap(-lens_cx + gr * 0.95, 0.02, 0.08, curve_r), _face_wrap(0.0, 0.05, 0.12, curve_r), _face_wrap(lens_cx - gr * 0.95, 0.02, 0.08, curve_r)]), PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK]), _const_radii(3, 0.11), 0.032, b)
			om.set_style(M.LEATHER, P.STITCHING, 8.0, a)
			var g_strap := _skull_strap_pts(p, 0.0, -0.02, 0.42, TAU - 0.42, 30, 0.048)
			om.ribbon_path(g_strap.pts, g_strap.nrms, _const_radii(31, 0.17), 0.035, b, false)
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.08)
			var bk_p: Vector3 = (g_strap.pts as PackedVector3Array)[8]
			var bk_n: Vector3 = (g_strap.nrms as PackedVector3Array)[8]
			om.rounded_box(Transform3D(_basis_y(bk_n), bk_p + bk_n * 0.02), Vector3(0.10, 0.045, 0.21), 0.015, gold)

		"mask", "butterfly_mask":
			var is_bf := shape == "butterfly_mask"
			var max_inner := maxf(lens_cx - 0.055, 0.20)
			var eye_hole_rx := minf(er * 0.96, max_inner * 0.88)
			var eye_hole_ry := eye_hole_rx * 0.84
			om.set_style(M.VELVET_FELT, P.GOLD_TRIM, 6.0, b, 0.05)
			for sx: float in [-1.0, 1.0]:
				var cx := sx * lens_cx
				var m_grid: Array = []
				var segs_m := 24
				for r_i in 4:
					var v := float(r_i) / 3.0
					var row := PackedVector3Array()
					for c_i in segs_m + 1:
						var ang := TAU * float(c_i % segs_m) / segs_m
						var ca := cos(ang)
						var sa := sin(ang)
						var ix := ca * eye_hole_rx
						var iy := sa * eye_hole_ry
						var outer_boost := (1.0 + 0.72 * maxf(0.0, ca * sx) + 0.35 * maxf(0.0, sa)) if is_bf else (1.0 + 0.52 * maxf(0.0, ca * sx) + 0.25 * maxf(0.0, sa))
						var wing_up := (0.34 if is_bf else 0.22) * pow(maxf(0.0, ca * sx), 2.0)
						var ox := ca * eye_hole_rx * (1.42 * outer_boost)
						var oy := sa * eye_hole_ry * (1.62 if is_bf else 1.50) + wing_up
						var px := cx + lerpf(ix, ox, v)
						px = maxf(px, 0.0) if sx > 0.0 else minf(px, 0.0)
						row.append(_face_wrap(px, 0.01 + lerpf(iy, oy, v), 0.035 + (1.0 - v) * 0.015, curve_r))
					m_grid.append(row)
				om.wing_sheet(m_grid, a, b, true, 0.038, 0.88)
			if is_bf:
				# Venetian masquerade center forehead gem & side feather plume!
				om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.32)
				om.gem(Transform3D(_basis_y(Vector3.BACK), _face_wrap(0.0, 0.22, 0.075, curve_r)), 0.11, 0.06, 6, b)
				om.set_style(M.FEATHER_HORN, P.NONE, 6.0, b.lightened(0.2))
				var pl_p := _face_wrap(lens_cx + eye_hole_rx * 1.45, 0.34, 0.04, curve_r)
				om.ellipsoid(Transform3D(Basis(Vector3.BACK, -0.45), pl_p + Vector3(0.18, 0.28, -0.08)), Vector3(0.12, 0.42, 0.035), b, 5, 10)
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			var m_strap := _skull_strap_pts(p, 0.0, 0.04, 0.55, TAU - 0.55, 26, 0.042)
			om.ribbon_path(m_strap.pts, m_strap.nrms, _const_radii(27, 0.085), 0.022, a.darkened(0.08), false)
			var back_knot: Vector3 = (m_strap.pts as PackedVector3Array)[13]
			om.ellipsoid(Transform3D(Basis.IDENTITY, back_knot), Vector3(0.09, 0.07, 0.07), b, 5, 8)
			for sx: float in [-1.0, 1.0]:
				om.ribbon_path(PackedVector3Array([back_knot, back_knot + Vector3(sx * 0.22, -0.14, -0.22), back_knot + Vector3(sx * 0.36, -0.32, -0.44)]), PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP]), PackedFloat32Array([0.09, 0.11, 0.13]), 0.018, b)

		"mustache":
			# Plump curly handlebar gentleman's mustache perched cleanly right below the nose!
			var my := -0.34
			om.set_style(M.PLUSH_FUR, P.NONE, 8.0, a.darkened(0.12))
			for sx: float in [-1.0, 1.0]:
				var pts := PackedVector3Array([
					_face_wrap(sx * 0.03, my + 0.02, 0.08, curve_r),
					_face_wrap(sx * 0.18, my + 0.01, 0.08, curve_r),
					_face_wrap(sx * 0.38, my - 0.05, 0.07, curve_r),
					_face_wrap(sx * 0.56, my - 0.02, 0.06, curve_r),
					_face_wrap(sx * 0.64, my + 0.09, 0.06, curve_r),
					_face_wrap(sx * 0.54, my + 0.15, 0.07, curve_r),
				])
				om.tube_path(pts, PackedFloat32Array([0.075, 0.095, 0.082, 0.055, 0.034, 0.018]), 9, a)

		"blush_stickers":
			# Puffy glossy star stickers on rosy blush patches, one on each cheek,
			# big enough (and far enough out of her fur) to read across the meadow.
			# The wardrobe picture shows one cheek's sticker, big; she wears both.
			for sx: float in ([1.0] if bool(p.get("icon", false)) else [-1.0, 1.0]):
				var cx := sx * (lens_cx + 0.06)
				var sp := _face_wrap(cx, -0.30, 0.10, curve_r)
				var n_out := Vector3(cx / curve_r, -0.15, 1.0).normalized()
				var turn := Basis(Vector3.UP, asin(clampf(cx / curve_r, -1.0, 1.0)))
				om.set_style(M.VELVET_FELT, P.NONE, 6.0, a.lightened(0.15), 0.15)
				om.ellipsoid(Transform3D(_basis_y(n_out), sp), Vector3(0.17, 0.022, 0.12), a.lightened(0.2), 8, 18)
				om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.65)
				om.star3d(Transform3D(turn * Basis(Vector3.BACK, sx * 0.2), sp + n_out * 0.04 + Vector3(sx * 0.03, 0.04, 0.0)), 0.15, 0.065, 0.045, 5, b)
				om.star3d(Transform3D(turn * Basis(Vector3.BACK, -sx * 0.3), sp + n_out * 0.035 + Vector3(-sx * 0.11, -0.07, 0.0)), 0.085, 0.038, 0.03, 5, a.lightened(0.1))

		_:
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b)
			om.ellipsoid(Transform3D.IDENTITY, Vector3(0.3, 0.3, 0.1), a)


# ---------------------------------------------------------------------------
# SLOT 3: MOUTH (10 shapes) — origin = bite point at mouth_pos, +Z forward,
# +X sideways out of her mouth, units = Rh. Mouth items are big and silly on
# purpose: cartoon-sized treats held sideways (like a cat carrying a fish), so
# they read from across the meadow and never cover her eyes.
# ---------------------------------------------------------------------------

## A big googly eye at `at` looking along `fwd`: a glossy white ball with a
## black pupil rolled off-centre (`look`, in the eye's own x/y) and a shine.
static func _googly(om: OutfitMesh, at: Vector3, fwd: Vector3, r: float, look := Vector2(0.0, -0.35)) -> void:
	var z := fwd.normalized()
	var x := (Vector3.UP.cross(z) if absf(z.y) < 0.95 else Vector3.RIGHT).normalized()
	var y := z.cross(x)
	var bs := Basis(x, y, z)
	om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color.WHITE)
	om.ellipsoid(Transform3D(bs, at), Vector3(r, r, r * 0.8), Color(0.98, 0.98, 1.0), 8, 14)
	var pupil := at + x * look.x * r * 0.42 + y * look.y * r * 0.42 + z * r * 0.6
	var ink := Color(0.05, 0.05, 0.08)
	om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, ink)
	om.ellipsoid(Transform3D(bs, pupil), Vector3(r * 0.5, r * 0.5, r * 0.3), ink, 6, 10)
	om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color.WHITE, 0.4)
	om.ellipsoid(Transform3D(bs, pupil + (y * 0.2 - x * 0.16) * r + z * r * 0.26), Vector3.ONE * r * 0.13, Color.WHITE, 4, 6)


## A plump heart facing +z in `xf` (two lobes and a point), `r` across.
static func _heart(om: OutfitMesh, xf: Transform3D, r: float, col: Color) -> void:
	for sx: float in [-1.0, 1.0]:
		om.ellipsoid(xf.translated_local(Vector3(sx * r * 0.42, r * 0.12, 0.0)), Vector3(r * 0.55, r * 0.55, r * 0.34), col, 6, 10)
	om.rounded_box(xf * Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(0.0, -r * 0.28, 0.0)), Vector3(r * 0.78, r * 0.78, r * 0.6), r * 0.2, col)


static func build_mouth(om: OutfitMesh, shape: String, a: Color, b: Color, _p: Dictionary) -> void:
	var X := Transform3D.IDENTITY
	var gold := Color(1.0, 0.84, 0.32)
	var leaf := Color(0.24, 0.66, 0.28)

	match shape:
		"rose":
			# A dramatic tango rose: long thorny stem, droopy leaves, huge bloom.
			om.set_style(M.CLOTH, P.NONE, 8.0, leaf)
			var st_pts := PackedVector3Array([Vector3(-0.62, -0.06, 0.08), Vector3(0.0, 0.0, 0.10), Vector3(0.5, 0.04, 0.16), Vector3(0.92, 0.07, 0.24)])
			om.tube_path(st_pts, PackedFloat32Array([0.04, 0.045, 0.048, 0.052]), 7, leaf)
			for k in 4:
				var t := lerpf(-0.45, 0.7, float(k) / 3.0)
				var side := 1.0 if k % 2 == 0 else -1.0
				om.lathe(Transform3D(Basis(Vector3.BACK, -side * 0.9), Vector3(t, 0.02 * t + side * 0.035, 0.11 + t * 0.08)),
					[Vector2(0.03, 0.0), Vector2(0.0, 0.08)], 6, leaf.darkened(0.2), {"cap_bottom": true})
			om.ellipsoid(Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.5), Vector3(-0.32, -0.14, 0.14)), Vector3(0.24, 0.04, 0.13), leaf.lightened(0.1), 5, 10)
			om.ellipsoid(Transform3D(Basis(Vector3.UP, -0.4) * Basis(Vector3.BACK, -0.45), Vector3(0.36, -0.1, 0.2)), Vector3(0.26, 0.04, 0.14), leaf.lightened(0.06), 5, 10)
			var bud := Vector3(1.1, 0.1, 0.3)
			om.set_style(M.VELVET_FELT, P.NONE, 6.0, a.lightened(0.15))
			# Stagger the petals in three increasingly upright whorls.
			om.ellipsoid(X.translated(bud), Vector3(0.24, 0.24, 0.22), a.darkened(0.24), 8, 14)
			for layer in 3:
				var count := 7 - layer * 2
				var r := 0.23 - layer * 0.074
				for k in count:
					var ang := TAU * float(k) / count + layer * 0.65
					var petal := Transform3D(Basis(Vector3.BACK, ang), bud)
					petal = petal.translated_local(Vector3(0.0, r, 0.09 + layer * 0.075))
					petal.basis *= Basis(Vector3.RIGHT, 0.52 + 0.35 * layer) * Basis(Vector3.UP, 0.36)
					var tint := a.darkened(layer * 0.10)
					om.ellipsoid(petal, Vector3(0.165 - layer * 0.03, 0.17 - layer * 0.035, 0.042), tint, 5, 10, 0.0, 0.0, 0.68, tint.lightened(0.19))

		"fish_snack":
			# A whole floppy fish, bitten in the middle like a cartoon cat's
			# catch: head out one side with googly eyes and a surprised "O",
			# a big tail fanned out the other side.
			var f_xf := Transform3D(Basis(Vector3.BACK, 0.1), Vector3(0.12, -0.16, 0.2))
			om.set_style(M.GLOSS_ENAMEL, P.STRIPES, 6.0, b)
			om.ellipsoid(f_xf, Vector3(0.78, 0.25, 0.2), a, 10, 20)
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			var tail := [
				PackedVector3Array([f_xf * Vector3(-0.68, 0.0, 0.0), f_xf * Vector3(-1.12, 0.36, 0.0)]),
				PackedVector3Array([f_xf * Vector3(-0.68, 0.0, 0.0), f_xf * Vector3(-0.98, 0.0, 0.0)]),
				PackedVector3Array([f_xf * Vector3(-0.68, 0.0, 0.0), f_xf * Vector3(-1.12, -0.36, 0.0)]),
			]
			om.wing_sheet(tail, b, a, true, 0.05, 0.9)
			om.ellipsoid(f_xf.translated_local(Vector3(0.0, 0.26, 0.0)), Vector3(0.26, 0.12, 0.035), b, 5, 10)
			om.ellipsoid(f_xf * Transform3D(Basis(Vector3.BACK, -0.6), Vector3(0.2, -0.22, 0.0)), Vector3(0.12, 0.07, 0.03), b, 4, 8)
			# Surprised round mouth at the nose end.
			var lips := Color(0.95, 0.45, 0.5)
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, lips)
			om.torus(f_xf * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.76, -0.02, 0.0)), 0.07, 0.03, 12, 6, lips)
			for sz: float in [-1.0, 1.0]:
				_googly(om, f_xf * Vector3(0.5, 0.07, sz * 0.15), f_xf.basis * Vector3(0.15, 0.1, sz), 0.12, Vector2(0.6 * sz, -0.2))

		"lollipop":
			# A giant swirl lollipop (bigger than her head) on a stick held
			# sideways, swirled on both sides, with a satin bow.
			var c := Vector3(1.32, 0.04, 0.22)
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color.WHITE)
			om.tube_path(PackedVector3Array([Vector3(-0.24, -0.03, 0.08), Vector3(0.3, 0.06, 0.13), c - Vector3(0.36, 0.11, 0.0)]),
				PackedFloat32Array([0.045, 0.045, 0.045]), 8, Color(0.98, 0.98, 0.99))
			var disc := Basis(Vector3.UP, -0.3)
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b)
			om.ellipsoid(Transform3D(disc, c), Vector3(0.46, 0.46, 0.1), a, 12, 24)
			for side: float in [1.0, -1.0]:
				var swirl := PackedVector3Array()
				for i in 44:
					var ang := float(i) * 0.5 * side
					var r := 0.04 + float(i) * 0.0094
					swirl.append(c + disc * Vector3(cos(ang) * r, sin(ang) * r, side * 0.096 * sqrt(maxf(0.0, 1.0 - pow(r / 0.47, 2.0)))))
				om.tube_path(swirl, _const_radii(swirl.size(), 0.036), 6, b)
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, Color.WHITE, 0.4)
			om.ellipsoid(Transform3D(disc, c + disc * Vector3(-0.2, 0.2, 0.1)), Vector3(0.07, 0.04, 0.02), Color.WHITE, 4, 8)
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			var bow := c - Vector3(0.42, 0.13, -0.01)
			for sx: float in [-1.0, 1.0]:
				om.ellipsoid(Transform3D(Basis(Vector3.BACK, sx * 0.5), bow + Vector3(0.0, sx * 0.09, 0.0)), Vector3(0.07, 0.11, 0.045), b, 4, 8)
			om.ellipsoid(X.translated(bow), Vector3(0.045, 0.045, 0.045), b.darkened(0.1), 4, 6)

		"pumpkin_bucket":
			# A trick-or-treat pail almost as big as her head, overflowing with
			# wrapped sweets (and a lollipop poking out), held by the handle.
			var S := 1.75
			var h_c := Vector3(0.0, -0.2, 0.22) * S
			om.set_style(M.METAL, P.NONE, 6.0, Color(0.18, 0.16, 0.22))
			om.torus(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), h_c), 0.2 * S, 0.022 * S, 18, 6, Color(0.18, 0.16, 0.22), 0.0, PI)
			var b_c := Vector3(0.0, -0.38, 0.22) * S
			om.set_style(M.CLOTH, P.NONE, 7.0, a.darkened(0.14))
			for k in 6:
				var ang := TAU * float(k) / 6.0
				om.ellipsoid(X.translated(b_c + Vector3(cos(ang) * 0.11, 0.0, sin(ang) * 0.11) * S), Vector3(0.17, 0.2, 0.17) * S, a, 6, 10)
			var carved := a.darkened(0.6)
			var glow_y := Color(1.0, 0.88, 0.25)
			om.set_style(M.CLOTH, P.NONE, 6.0, carved)
			for sx: float in [-1.0, 1.0]:
				om.star3d(X.translated(b_c + Vector3(sx * 0.09, 0.04, 0.245) * S), 0.075 * S, 0.04 * S, 0.02 * S, 4, carved)
			om.rounded_box(X.translated(b_c + Vector3(0.0, -0.07, 0.255) * S), Vector3(0.22, 0.07, 0.025) * S, 0.02 * S, carved)
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, glow_y, 1.1)
			for sx: float in [-1.0, 1.0]:
				om.star3d(X.translated(b_c + Vector3(sx * 0.09, 0.04, 0.265) * S), 0.05 * S, 0.025 * S, 0.02 * S, 4, glow_y)
			om.rounded_box(X.translated(b_c + Vector3(0.0, -0.07, 0.27) * S), Vector3(0.16, 0.035, 0.02) * S, 0.012 * S, glow_y)
			# Wrapped sweets with twisted ends piled on top.
			var c_cols := [Color(1.0, 0.35, 0.55), Color(0.35, 0.88, 0.65), Color(0.45, 0.72, 1.0), Color(1.0, 0.84, 0.28), b]
			for k in 5:
				var ang := TAU * float(k) / 5.0 + 0.3
				var cp := b_c + Vector3(cos(ang) * 0.1, 0.2 + (k % 2) * 0.05, sin(ang) * 0.1) * S
				var cb := Basis(Vector3.UP, ang) * Basis(Vector3.BACK, 0.3 * (k % 3 - 1))
				var cc: Color = c_cols[k]
				om.set_style(M.GLOSS_ENAMEL, P.STRIPES if k % 2 == 0 else P.NONE, 8.0, Color.WHITE)
				om.ellipsoid(Transform3D(cb, cp), Vector3(0.07, 0.05, 0.05) * S, cc, 5, 8)
				for sx: float in [-1.0, 1.0]:
					om.lathe(Transform3D(cb * Basis(Vector3.BACK, -sx * PI * 0.5), cp + cb.x * sx * 0.06 * S),
						[Vector2(0.0, 0.0), Vector2(0.035 * S, 0.05 * S)], 6, cc.lightened(0.2), {"cap_top": true})
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color.WHITE)
			om.tube_path(PackedVector3Array([b_c + Vector3(0.08, 0.1, 0.0) * S, b_c + Vector3(0.22, 0.24, 0.04) * S]), PackedFloat32Array([0.012 * S, 0.012 * S]), 6, Color.WHITE)
			om.set_style(M.GLOSS_ENAMEL, P.STRIPES, 9.0, Color.WHITE)
			om.ellipsoid(Transform3D(Basis(Vector3.UP, -0.4), b_c + Vector3(0.25, 0.3, 0.05) * S), Vector3(0.09, 0.09, 0.03) * S, c_cols[0], 6, 12)

		"carrot":
			# A giant cartoon carrot held sideways, with a bite out of the tip
			# and a wild leafy tuft.
			var c_xf := Transform3D(Basis(Vector3.BACK, -PI * 0.5) * Basis(Vector3.UP, 0.2), Vector3(-0.52, -0.03, 0.14))
			om.set_style(M.CLOTH, P.STRIPES, 9.0, a.darkened(0.14))
			om.lathe(c_xf, [Vector2(0.05, 0.0), Vector2(0.14, 0.34), Vector2(0.22, 0.8), Vector2(0.25, 1.2), Vector2(0.0, 1.3)], 16, a)
			# The bite: two pale nibbled scoops near the tip.
			om.set_style(M.CLOTH, P.NONE, 7.0, a.lightened(0.35))
			for k in 2:
				om.ellipsoid(c_xf * Transform3D(Basis.IDENTITY, Vector3(0.09, 0.12 + k * 0.1, 0.03)), Vector3(0.06, 0.06, 0.05), a.lightened(0.4), 4, 8)
			om.set_style(M.CLOTH, P.NONE, 7.0, leaf)
			for k in 7:
				var ang := lerpf(-0.8, 0.8, float(k) / 6.0)
				var g_xf := c_xf * Transform3D(Basis(Vector3.BACK, ang) * Basis(Vector3.RIGHT, 0.25 * sin(float(k) * 2.0)), Vector3(0.0, 1.26, 0.0))
				om.ellipsoid(g_xf.translated_local(Vector3(0.0, 0.24, 0.0)), Vector3(0.07, 0.27, 0.045), leaf if k % 2 == 0 else leaf.lightened(0.15), 4, 8)

		"love_letter":
			# A big love letter held by its top edge, with three hearts boinging
			# out of it on springs.
			var e_xf := Transform3D(Basis(Vector3.RIGHT, 0.3) * Basis(Vector3.UP, 0.15), Vector3(0.0, -0.3, 0.26))
			var cream := Color(0.99, 0.96, 0.9)
			om.set_style(M.CLOTH, P.NONE, 6.0, cream.darkened(0.14))
			om.rounded_box(e_xf, Vector3(0.88, 0.6, 0.06), 0.022, cream)
			var crease := cream.darkened(0.2)
			om.tube_path(PackedVector3Array([e_xf * Vector3(-0.43, 0.29, 0.034), e_xf * Vector3(0.0, -0.05, 0.034), e_xf * Vector3(0.43, 0.29, 0.034)]),
				PackedFloat32Array([0.016, 0.016, 0.016]), 5, crease)
			om.tube_path(PackedVector3Array([e_xf * Vector3(-0.43, -0.29, 0.034), e_xf * Vector3(-0.11, 0.0, 0.034)]), PackedFloat32Array([0.011, 0.011]), 5, crease)
			om.tube_path(PackedVector3Array([e_xf * Vector3(0.43, -0.29, 0.034), e_xf * Vector3(0.11, 0.0, 0.034)]), PackedFloat32Array([0.011, 0.011]), 5, crease)
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, a)
			_heart(om, e_xf.translated_local(Vector3(0.0, -0.05, 0.06)), 0.2, a)
			# Boing! Hearts on coiled springs.
			var pops := [[Vector3(-0.3, 0.05, 0.03), Vector3(-0.42, 0.16, 0.44), a.lightened(0.15)],
				[Vector3(0.05, -0.15, 0.03), Vector3(0.08, -0.2, 0.52), b],
				[Vector3(0.32, 0.08, 0.03), Vector3(0.44, 0.16, 0.42), a.lerp(b, 0.5)]]
			for pop in pops:
				var p0: Vector3 = e_xf * (pop[0] as Vector3)
				var p1: Vector3 = p0 + e_xf.basis * (pop[1] as Vector3)
				var d := (p1 - p0).normalized()
				var u := d.cross(Vector3.UP).normalized()
				var w := u.cross(d)
				var coil := PackedVector3Array()
				for i in 41:
					var t := float(i) / 40.0
					var ang := t * TAU * 6.0
					coil.append(p0.lerp(p1, t) + (u * cos(ang) + w * sin(ang)) * 0.035)
				om.set_style(M.METAL, P.NONE, 6.0, Color(0.85, 0.86, 0.9), 0.1)
				om.tube_path(coil, _const_radii(coil.size(), 0.009), 5, Color(0.85, 0.86, 0.9))
				var hc: Color = pop[2]
				om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, hc)
				_heart(om, Transform3D(Basis(Vector3.UP, atan2(d.x, d.z) * 0.5), p1 + d * 0.08), 0.15, hc)

		"clover":
			# A giant lucky four-leaf clover held like a fan, with heart-shaped
			# leaves, a pale chevron on each, and a golden dewdrop.
			om.set_style(M.CLOTH, P.NONE, 8.0, a)
			var st := PackedVector3Array([Vector3(-0.2, -0.02, 0.06), Vector3(0.36, 0.0, 0.18), Vector3(0.82, 0.02, 0.28)])
			om.tube_path(st, PackedFloat32Array([0.035, 0.035, 0.04]), 6, a.darkened(0.15))
			var center := Vector3(1.0, 0.04, 0.3)
			for k in 4:
				var ang := TAU * float(k) / 4.0 + 0.4
				var lb := Basis(Vector3.BACK, ang - PI * 0.5)
				var lc := center + Vector3(cos(ang), sin(ang), 0.0) * 0.2
				var col: Color = a if k % 2 == 0 else a.lightened(0.12)
				om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, a.lightened(0.15))
				for sx: float in [-1.0, 1.0]:
					om.ellipsoid(Transform3D(lb, lc + lb * Vector3(sx * 0.1, 0.06, 0.0)), Vector3(0.14, 0.17, 0.035), col, 6, 10)
				om.set_style(M.CLOTH, P.NONE, 6.0, Color.WHITE)
				om.tube_path(PackedVector3Array([lc + lb * Vector3(-0.08, 0.06, 0.04), lc + lb * Vector3(0.0, -0.03, 0.04), lc + lb * Vector3(0.08, 0.06, 0.04)]),
					PackedFloat32Array([0.012, 0.012, 0.012]), 4, Color(0.92, 1.0, 0.9))
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, gold, 0.4)
			om.ellipsoid(X.translated(center + Vector3(0.0, 0.0, 0.06)), Vector3(0.07, 0.07, 0.055), gold, 6, 10)

		"candy_cane":
			# A giant peppermint cane held sideways, its hook curling down over
			# the outer end, tied with a satin bow.
			var pts := PackedVector3Array([Vector3(-0.48, -0.03, 0.12), Vector3(0.1, 0.03, 0.14), Vector3(0.66, 0.09, 0.16)])
			var hook_c := Vector3(0.66, -0.2, 0.16)
			for k in range(1, 13):
				var ang := lerpf(PI * 0.5, -PI * 0.62, float(k) / 12.0)
				pts.append(hook_c + Vector3(cos(ang), sin(ang), 0.0) * 0.29)
			om.set_style(M.GLOSS_ENAMEL, P.STRIPES, 11.0, b)
			om.tube_path(pts, _const_radii(pts.size(), 0.075), 10, a)
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, leaf)
			var bow := Vector3(0.5, 0.08, 0.24)
			for sx: float in [-1.0, 1.0]:
				om.ellipsoid(Transform3D(Basis(Vector3.BACK, sx * 0.5), bow + Vector3(sx * 0.08, 0.04, 0.0)), Vector3(0.09, 0.06, 0.04), leaf, 4, 8)
				om.tube_path(PackedVector3Array([bow, bow + Vector3(sx * 0.05, -0.16, 0.02)]), PackedFloat32Array([0.018, 0.014]), 4, leaf)
			om.ellipsoid(X.translated(bow), Vector3(0.04, 0.04, 0.04), leaf.darkened(0.15), 4, 6)

		"mini_wand":
			# A fairy wand held sideways, topped with a big happy star (googly
			# eyes and a grin), trailing ribbons and little twinkles.
			om.set_style(M.SATIN_SILK, P.STRIPES, 7.0, b)
			om.tube_path(PackedVector3Array([Vector3(-0.26, -0.02, 0.1), Vector3(0.36, 0.02, 0.18), Vector3(0.8, 0.04, 0.28)]),
				PackedFloat32Array([0.035, 0.04, 0.045]), 8, b)
			var tip := Vector3(1.12, 0.08, 0.32)
			var face := Basis(Vector3.UP, 0.3) * Basis(Vector3.BACK, -0.15)
			om.set_style(M.METAL, P.NONE, 6.0, a, 0.5)
			om.star3d(Transform3D(face, tip), 0.46, 0.21, 0.14, 5, a)
			for sx: float in [-1.0, 1.0]:
				_googly(om, tip + face * Vector3(sx * 0.1, 0.05, 0.08), face.z, 0.075, Vector2(-0.3 * sx, -0.3))
			var smile := Color(0.3, 0.12, 0.18)
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, smile)
			var grin := PackedVector3Array()
			for k in 7:
				var t := lerpf(-1.0, 1.0, float(k) / 6.0)
				grin.append(tip + face * Vector3(t * 0.08, -0.08 - 0.04 * (1.0 - t * t), 0.085))
			om.tube_path(grin, _const_radii(grin.size(), 0.016), 5, smile)
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.7)
			for k in 3:
				var ang := 0.6 + float(k) * 1.1
				om.star3d(Transform3D(face, tip + face * Vector3(cos(ang) * 0.62, sin(ang) * 0.5, 0.02)), 0.07, 0.025, 0.03, 4, b)
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			for k in 2:
				var rib := PackedVector3Array()
				for i in 8:
					var t := float(i) / 7.0
					rib.append(Vector3(0.8 + 0.04 * k - t * 0.1, 0.0 - t * 0.48, 0.28 + sin(t * 6.0 + k * 1.5) * 0.06))
				om.tube_path(rib, _const_radii(rib.size(), 0.024), 5, a.lerp(b, 0.5) if k == 0 else b)

		"yarn_mouth":
			# She caught the yarn! A big ball out to one side, the strand still in
			# her mouth, and a long tangle looping down beneath.
			var yc := Vector3(0.78, -0.14, 0.24)
			om.set_style(M.KNIT, P.NONE, 9.0, b)
			om.ellipsoid(X.translated(yc), Vector3(0.34, 0.32, 0.34), a, 10, 16)
			om.set_style(M.KNIT, P.NONE, 10.0, a)
			for k in 3:
				om.torus(Transform3D(Basis(Vector3.RIGHT, 0.7 + k * 0.6) * Basis(Vector3.BACK, k * 0.9), yc), 0.32, 0.04, 22, 6, a.lightened(0.08) if k % 2 == 0 else b)
			var strand := PackedVector3Array([Vector3(-0.42, -0.06, 0.1), Vector3(0.0, 0.0, 0.12), Vector3(0.3, -0.04, 0.18), yc + Vector3(-0.3, 0.06, 0.02)])
			om.tube_path(strand, _const_radii(strand.size(), 0.026), 6, a)
			var tangle := PackedVector3Array()
			for i in 40:
				var t := float(i) / 39.0
				var ang := t * TAU * 2.5
				tangle.append(yc + Vector3(0.1 + sin(ang) * 0.16 - t * 0.3, -0.3 - t * 0.5 + cos(ang) * 0.1, 0.05 + cos(ang * 0.7) * 0.12))
			om.tube_path(tangle, _const_radii(tangle.size(), 0.022), 5, a)

		_:
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b)
			om.ellipsoid(X.translated(Vector3(0.0, 0.0, 0.20)), Vector3(0.18, 0.18, 0.18), a)

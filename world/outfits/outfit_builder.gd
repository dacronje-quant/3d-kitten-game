class_name OutfitBuilder
extends RefCounted
## Builds high-craft procedural outfit meshes and dresses a Kitten in them.
## Uses OutfitMesh (procedural PBR weaves, knits, velvet, leather, metals,
## faceted gems, optical glass lenses, iridescent gossamer wings, sheer tulle)
## and exact per-breed anatomical measurements + live fur-shell clearances.
##
## Soft torso & draped garments (cape, tutu, shell, sweater, scarf, bandana)
## are skinned directly to the Kitten's 28-bone skeleton so they deform with
## every walk, run, sit, stretch, jump and dance without clipping.
##
##   OutfitBuilder.dress(kitten, {"hat": "crown_golden", "face": "eye_patch_coal"})
##   OutfitBuilder.make_mesh(item)  (stand-alone preview, e.g. RewardPop)

const META := "_outfit"
const MAX_CACHE := 400
const M := OutfitMesh.Mat
const P := OutfitMesh.Pat
const T := OutfitMesh.Trans
const B := KittenBuilder.Bone

const SKINNED_SHAPES := ["cape", "tutu", "shell", "sweater", "scarf", "bandana"]

static var _cache: Dictionary = {}


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

## Removes old outfit pieces and attaches the equipped ones (slot name -> item id).
static func dress(kitten: Kitten, equipped: Dictionary) -> void:
	if kitten == null or kitten.skeleton == null or kitten.info.is_empty():
		return
	for c in kitten.skeleton.get_children():
		if c.has_meta(META):
			kitten.skeleton.remove_child(c)
			c.queue_free()
	var fit := _measure_kitten(kitten)
	for slot in equipped:
		var item := OutfitCatalog.get_item(str(equipped[slot]))
		if item.is_empty() or int(item.slot) == OutfitCatalog.Slot.COAT:
			continue
		var shape: String = str(item.get("shape", ""))
		if shape in SKINNED_SHAPES and kitten.mesh_instance and kitten.mesh_instance.skin:
			var sm := _build_skinned_garment(item, kitten, fit)
			if sm != null and sm.get_surface_count() > 0:
				var mi := MeshInstance3D.new()
				mi.mesh = sm
				mi.skin = kitten.mesh_instance.skin
				mi.skeleton = NodePath("..")
				mi.set_meta(META, true)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				kitten.skeleton.add_child(mi)
				continue
		_attach_rigid(kitten, item, fit)


static func _attach_rigid(kitten: Kitten, item: Dictionary, fit: Dictionary) -> void:
	var rh: float = fit.rh
	var hc: Vector3 = fit.hc
	var bone := "head"
	var at := hc + Vector3(0.0, fit.head_ry + fit.fur_crown, 0.0)
	var basis := Basis.IDENTITY
	var s := rh
	var params := {}
	match int(item.slot):
		OutfitCatalog.Slot.HAT:
			bone = "head"
			at = hc + Vector3(0.0, fit.head_ry + fit.fur_crown, 0.0)
			s = rh
			params = _hat_params(fit)
		OutfitCatalog.Slot.FACE:
			bone = "head"
			var el: Vector3 = fit.eye_l
			var er: Vector3 = fit.eye_r
			at = Vector3(0.0, (el.y + er.y) * 0.5, fit.eye_front_z + 0.055 * rh)
			s = rh
			params = _face_params(fit, at)
		OutfitCatalog.Slot.NECK:
			bone = "neck"
			at = fit.neck_mid
			basis = fit.neck_basis
			s = rh
			params = _neck_params(fit)
		OutfitCatalog.Slot.BACK:
			bone = "chest"
			var sec: Dictionary = fit.shoulder_sec
			at = Vector3(0.0, (sec.center as Vector3).y + float(sec.ry) + fit.fur_body, (sec.center as Vector3).z)
			s = fit.body_ry
			params = _back_params(fit)
	var idx := kitten.skeleton.find_bone(bone)
	if idx < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	att.set_meta(META, true)
	kitten.skeleton.add_child(att)
	var mi := MeshInstance3D.new()
	mi.mesh = make_mesh(item, params)
	var bone_rest := kitten.skeleton.get_bone_global_rest(idx).origin
	mi.transform = Transform3D(basis.scaled(Vector3.ONE * s), at - bone_rest)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	att.add_child(mi)


## Builds a standalone (un-skinned) outfit mesh in normalized item units.
## Used both for rigid BoneAttachment3D items and for RewardPop previews.
## With `keep` false a newly built mesh is not cached (one-off uses such as the
## wardrobe pictures, which would otherwise keep every item in memory).
static func make_mesh(item: Dictionary, params := {}, keep := true) -> ArrayMesh:
	var norm := _normalize_params(int(item.get("slot", 0)), params)
	var key := "%s|%s" % [item.get("id", ""), str(norm)]
	if _cache.has(key):
		return _cache[key]
	var om := OutfitMesh.new()
	var a: Color = item.colors[0]
	var b: Color = item.colors[1]
	var shape: String = str(item.get("shape", ""))
	var slot: int = int(item.get("slot", 0))
	match slot:
		OutfitCatalog.Slot.HAT:
			_build_hat(om, shape, a, b, norm, item)
		OutfitCatalog.Slot.FACE:
			_build_face(om, shape, a, b, norm)
		OutfitCatalog.Slot.NECK:
			_build_neck(om, shape, a, b, norm)
		OutfitCatalog.Slot.BACK:
			_build_back(om, shape, a, b, norm)
		_:
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.35)
			om.star3d(Transform3D.IDENTITY, 0.55, 0.25, 0.22, 5, a)
	var mesh := om.commit(null, false)
	if not keep:
		return mesh
	if _cache.size() >= MAX_CACHE:
		_cache.clear()
	_cache[key] = mesh
	return mesh


## A soft garment (SKINNED_SHAPES) in the exact shape it takes on `kitten`,
## in her rest pose and model space. Used for the wardrobe pictures.
static func garment_mesh(item: Dictionary, kitten: Kitten) -> ArrayMesh:
	if kitten == null or kitten.info.is_empty():
		return make_mesh(item)
	return _build_skinned_garment(item, kitten, _measure_kitten(kitten))


# ---------------------------------------------------------------------------
# Anatomical & Fur-Shell Measurement
# ---------------------------------------------------------------------------

static func _measure_kitten(kitten: Kitten) -> Dictionary:
	var info := kitten.info
	var br := kitten.get_breed()
	var has_shells := br.fur_length > 0.01 and kitten.fur_quality > 0
	var fur_m := ((0.003 + 0.024 * br.fur_length) * clampf(1.0 / maxf(br.size, 0.01), 0.75, 1.0)) if has_shells else 0.0
	var ruff := br.ruff
	var soft := br.fur_softness

	var rh: float = float(info.get("head_radius", 0.082))
	var hc: Vector3 = info.get("head_center", Vector3(0.0, 0.3, 0.1))
	var eye_l: Vector3 = info.get("eye_l", _bone_pos(kitten, "eye_l"))
	var eye_r: Vector3 = info.get("eye_r", _bone_pos(kitten, "eye_r"))
	var eye_r_rad: float = float(info.get("eye_radius", rh * 0.3))
	var ear_base_l: Vector3 = info.get("ear_base_l", _bone_pos(kitten, "ear_l"))
	var neck_base: Vector3 = info.get("neck_base", _bone_pos(kitten, "neck"))
	var neck_top: Vector3 = info.get("neck_top", hc + Vector3(0.0, -rh * 0.45, -rh * 0.25))
	var neck_axis := (neck_top - neck_base)
	neck_axis = neck_axis.normalized() if neck_axis.length_squared() > 1e-8 else Vector3.UP
	var neck_fwd := Vector3.RIGHT.cross(neck_axis).normalized()
	var neck_basis := Basis(Vector3.RIGHT, neck_axis, neck_fwd)
	var neck_mid := neck_base.lerp(neck_top, 0.56)
	var body_ry: float = float(info.get("body_ry", 0.07))
	var body_rx: float = float(info.get("body_rx", 0.065))
	var body_len: float = float(info.get("body_length", 0.25))

	var fur_crown := fur_m * 0.60 * 0.86
	var fur_brow := fur_m * 0.42 * 0.84
	var fur_temple := fur_m * (0.67 + 0.32 * ruff) * 0.86
	var fur_cheek := fur_m * (0.80 + 0.90 * ruff) * 0.82
	var fur_neck := fur_m * (1.0 + 1.38 * ruff) * (1.0 - 0.14 * soft) * 0.88
	var fur_body := fur_m * 0.90
	var fur_chest := fur_m * (1.15 + 0.65 * ruff) * 0.86

	return {
		"info": info,
		"breed": br,
		"rh": rh,
		"hc": hc,
		"head_rx": float(info.get("head_rx", rh * 1.08)),
		"head_ry": float(info.get("head_ry", rh * 0.92)),
		"head_rz_front": float(info.get("head_rz_front", rh * 0.96)),
		"head_rz_back": float(info.get("head_rz_back", rh * 0.96)),
		"cheek_x": float(info.get("cheek_x", rh * 0.88)),
		"face_flat": float(info.get("face_flat", 0.0)),
		"eye_l": eye_l,
		"eye_r": eye_r,
		"eye_r_rad": eye_r_rad,
		"eye_front_z": float(info.get("eye_front_z", eye_l.z + eye_r_rad * 1.07)),
		"nose_pos": info.get("nose_pos", hc + Vector3(0.0, -rh * 0.2, rh * 0.96)),
		"ear_base_l": ear_base_l,
		"ear_width": float(info.get("ear_width", 0.064)),
		"ear_height": float(info.get("ear_height", 0.07)),
		"ear_fold": float(info.get("ear_fold", 0.0)),
		"ear_top_y": float(info.get("ear_top_y", ear_base_l.y + 0.06)),
		"ear_gap_x": float(info.get("ear_gap_x", rh * 0.35)),
		"neck_base": neck_base,
		"neck_top": neck_top,
		"neck_mid": neck_mid,
		"neck_axis": neck_axis,
		"neck_basis": neck_basis,
		"neck_r_mid": float(info.get("neck_r_mid", 0.056)),
		"body_rx": body_rx,
		"body_ry": body_ry,
		"body_length": body_len,
		"shoulder_sec": KittenBuilder.body_section(info, 0.72),
		"fur_m": fur_m,
		"fur_crown": fur_crown,
		"fur_brow": fur_brow,
		"fur_temple": fur_temple,
		"fur_cheek": fur_cheek,
		"fur_neck": fur_neck,
		"fur_body": fur_body,
		"fur_chest": fur_chest,
	}


static func _bone_pos(kitten: Kitten, bone: String) -> Vector3:
	var i := kitten.skeleton.find_bone(bone)
	return kitten.skeleton.get_bone_global_rest(i).origin if i >= 0 else Vector3.ZERO


static func _hat_params(fit: Dictionary) -> Dictionary:
	var rh: float = fit.rh
	var hc: Vector3 = fit.hc
	var crown_y: float = hc.y + fit.head_ry + fit.fur_crown
	var eb: Vector3 = fit.ear_base_l
	return {
		"head_rx": (fit.head_rx + fit.fur_temple) / rh,
		"head_rz": ((fit.head_rz_front + fit.head_rz_back) * 0.5 + fit.fur_brow) / rh,
		"ear_x": absf(eb.x - hc.x) / rh,
		"ear_y": (eb.y - crown_y) / rh,
		"ear_z": (eb.z - hc.z) / rh,
		"ear_w": fit.ear_width / rh,
		"ear_gap": fit.ear_gap_x / rh,
		"ear_top": (fit.ear_top_y - crown_y) / rh,
		"ear_fold": fit.ear_fold,
		"fur_c": fit.fur_crown / rh,
	}


static func _face_params(fit: Dictionary, face_origin: Vector3) -> Dictionary:
	var rh: float = fit.rh
	var hc: Vector3 = fit.hc
	var el: Vector3 = fit.eye_l
	var eb: Vector3 = fit.ear_base_l
	return {
		"eye_dx": absf(el.x) / rh,
		"eye_r": fit.eye_r_rad / rh,
		"head_rx": (fit.head_rx + fit.fur_temple) / rh,
		"head_ry": (fit.head_ry + fit.fur_crown) / rh,
		"head_rz_b": (fit.head_rz_back + fit.fur_temple) / rh,
		"hc_y": (hc.y - face_origin.y) / rh,
		"hc_z": (hc.z - face_origin.z) / rh,
		"ear_z": (eb.z - face_origin.z) / rh,
		"ear_y": (eb.y - face_origin.y) / rh,
		"fur_t": fit.fur_temple / rh,
	}


static func _neck_params(fit: Dictionary) -> Dictionary:
	var rh: float = fit.rh
	var rx_c: float = (fit.neck_r_mid + fit.fur_neck * 0.88 + 0.005) / rh
	var rz_c: float = (maxf(fit.neck_r_mid * 1.14, fit.body_rx * 0.96) + fit.fur_neck * 0.96 + 0.011) / rh
	return {
		"neck_rx": rx_c,
		"neck_rz": rz_c,
	}


static func _back_params(fit: Dictionary) -> Dictionary:
	var bry: float = maxf(fit.body_ry, 0.02)
	var sec: Dictionary = fit.shoulder_sec
	return {
		"body_rx": (float(sec.rx) + fit.fur_body) / bry,
		"body_len": fit.body_length / bry,
		"fur_b": fit.fur_body / bry,
	}


static func _q(v: float, step := 0.04) -> float:
	return snappedf(v, step)


static func _normalize_params(slot: int, p: Dictionary) -> Dictionary:
	match slot:
		OutfitCatalog.Slot.HAT:
			return {
				"head_rx": _q(float(p.get("head_rx", 1.15))),
				"head_rz": _q(float(p.get("head_rz", 1.00))),
				"ear_x": _q(float(p.get("ear_x", 0.50))),
				"ear_y": _q(float(p.get("ear_y", -0.32))),
				"ear_z": _q(float(p.get("ear_z", 0.06))),
				"ear_w": _q(float(p.get("ear_w", 0.72))),
				"ear_gap": _q(float(p.get("ear_gap", 0.36))),
				"ear_top": _q(float(p.get("ear_top", 0.45))),
				"ear_fold": _q(float(p.get("ear_fold", 0.0)), 0.2),
				"fur_c": _q(float(p.get("fur_c", 0.08))),
			}
		OutfitCatalog.Slot.FACE:
			return {
				"eye_dx": _q(float(p.get("eye_dx", 0.39))),
				"eye_r": _q(float(p.get("eye_r", 0.30))),
				"head_rx": _q(float(p.get("head_rx", 1.15))),
				"head_ry": _q(float(p.get("head_ry", 0.98))),
				"head_rz_b": _q(float(p.get("head_rz_b", 1.04))),
				"hc_y": _q(float(p.get("hc_y", -0.05))),
				"hc_z": _q(float(p.get("hc_z", -1.06))),
				"ear_z": _q(float(p.get("ear_z", -1.00))),
				"ear_y": _q(float(p.get("ear_y", 0.55))),
				"fur_t": _q(float(p.get("fur_t", 0.08))),
			}
		OutfitCatalog.Slot.NECK:
			return {
				"neck_rx": _q(float(p.get("neck_rx", 0.88))),
				"neck_rz": _q(float(p.get("neck_rz", 0.95))),
			}
		OutfitCatalog.Slot.BACK:
			return {
				"body_rx": _q(float(p.get("body_rx", 1.02))),
				"body_len": _q(float(p.get("body_len", 3.3))),
				"fur_b": _q(float(p.get("fur_b", 0.14))),
				# Wardrobe pictures leave off the straps that loop round her chest.
				"icon": bool(p.get("icon", false)),
			}
	return {}


# ---------------------------------------------------------------------------
# Shared Geometric Helpers
# ---------------------------------------------------------------------------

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
		# ang = 0 is +Z (front), PI/2 is +X (left), PI is -Z (back), -PI/2 is -X (right)
		var dir_local := rot * Vector3(sin(ang), y_off, cos(ang)).normalized()
		var rz := rzf if dir_local.z >= 0.0 else rzb
		var surf := Vector3(dir_local.x * rx, dir_local.y * ry, dir_local.z * rz)
		pts.append(hc + surf)
		nrms.append(Vector3(surf.x / (rx * rx), surf.y / (ry * ry), surf.z / (rz * rz)).normalized())
	return {"pts": pts, "nrms": nrms}


# ---------------------------------------------------------------------------
# SLOT 1: HATS (22 shapes) — origin at crown_top, +Z forward, units = Rh
# ---------------------------------------------------------------------------

static func _build_hat(om: OutfitMesh, shape: String, a: Color, b: Color, p: Dictionary, item: Dictionary) -> void:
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
	var gold := Color(1.0, 0.82, 0.30)

	match shape:
		"beanie":
			# Chunky cable-knit wool beanie with folded ribbed cuff, ear cutout arches & fluffy pom-pom.
			om.set_style(M.KNIT, P.STRIPES, 7.0, a.darkened(0.14))
			var dome_prof := [
				Vector2(0.84, -0.30), Vector2(0.86, -0.16), Vector2(0.82, 0.04),
				Vector2(0.68, 0.26), Vector2(0.42, 0.42), Vector2(0.12, 0.49), Vector2(0.0, 0.50),
			]
			om.lathe(X, dome_prof, 24, a, {"ellip": ellip, "ear_cutouts": ear_cut, "ao_bot": 0.84, "u_rep": 2.0, "cap_bottom": true})
			# Rolled ribbed knit cuff in secondary color.
			om.set_style(M.KNIT, P.NONE, 9.0, b.darkened(0.1))
			var cuff_prof := [
				Vector2(0.82, -0.34), Vector2(0.92, -0.31), Vector2(0.94, -0.20),
				Vector2(0.91, -0.11), Vector2(0.83, -0.10),
			]
			om.lathe(X, cuff_prof, 24, b, {"ellip": ellip, "ear_cutouts": ear_cut, "ao_bot": 0.82, "u_rep": 2.5})
			# Fluffy plush pom-pom on top.
			om.set_style(M.PLUSH_FUR, P.NONE, 8.0, b.lightened(0.1))
			om.ellipsoid(X.translated(Vector3(0.0, 0.58, 0.0)), Vector3(0.22, 0.20, 0.22), b, 8, 14, 0.14, 1.7, 0.84)

		"cap":
			# 6-panel stitched cotton baseball cap with ear arches, curved duckbill visor & top button.
			om.set_style(M.CLOTH, P.STITCHING, 6.0, b)
			var cap_prof := [
				Vector2(0.82, -0.26), Vector2(0.84, -0.10), Vector2(0.76, 0.10),
				Vector2(0.56, 0.26), Vector2(0.24, 0.36), Vector2(0.0, 0.38),
			]
			om.lathe(X, cap_prof, 24, a, {"ellip": ellip, "ear_cutouts": ear_cut, "cap_bottom": true, "u_rep": 2.0})
			# Subtle 6-panel stitched ribs radiating from button.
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
			# Curved bent duckbill visor extending forward cleanly above brow fur.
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
					var px := base_x * (1.0 + v * 0.12)
					var pz := base_z + ext
					var py := -0.18 - 0.14 * u * u * (0.3 + 0.7 * v) - 0.06 * v
					row.append(Vector3(px, py, pz))
				v_grid.append(row)
			om.wing_sheet(v_grid, b, b.darkened(0.1), true, 0.045, 0.88, b.darkened(0.18))
			# Glossy covered top button.
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b)
			om.ellipsoid(X.translated(Vector3(0.0, 0.39, 0.0)), Vector3(0.09, 0.055, 0.09), b, 6, 10)

		"party_hat":
			# Festive polka-dot cone perched cleanly between the ears with ruffled satin trim & pom.
			var br := minf(gap_r * 1.08, 0.52)
			om.set_style(M.CLOTH, P.POLKA_DOTS, 4.5, b)
			var cone_prof := [
				Vector2(br, -0.06), Vector2(br * 0.72, 0.32), Vector2(br * 0.38, 0.75),
				Vector2(0.04, 1.18), Vector2(0.0, 1.22),
			]
			om.lathe(X, cone_prof, 20, a, {"cap_bottom": true, "u_rep": 2.0, "ao_bot": 0.88})
			# Scalloped ruffled satin trim frill around base.
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			for k in 14:
				var ang := TAU * float(k) / 14.0
				var p_f := Vector3(cos(ang) * (br + 0.03), -0.04, sin(ang) * (br + 0.03))
				om.ellipsoid(Transform3D(Basis(Vector3.UP, -ang), p_f), Vector3(0.095, 0.08, 0.11), b if k % 2 == 0 else a.lightened(0.35), 5, 8)
			# Fluffy pom-pom on tip.
			om.set_style(M.PLUSH_FUR, P.NONE, 8.0, b)
			om.ellipsoid(X.translated(Vector3(0.0, 1.24, 0.0)), Vector3(0.16, 0.15, 0.16), b, 7, 12, 0.16, 2.3)

		"beret":
			# Chic Parisian brushed wool felt beret tilted jauntily on the crown.
			var tilt := Transform3D(Basis(Vector3.BACK, 0.24) * Basis(Vector3.RIGHT, -0.08), Vector3(0.08, 0.04, -0.02))
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, a.lightened(0.15))
			var beret_prof := [
				Vector2(0.46, -0.10), Vector2(0.68, -0.06), Vector2(0.92, 0.03),
				Vector2(0.96, 0.14), Vector2(0.82, 0.25), Vector2(0.46, 0.31), Vector2(0.0, 0.33),
			]
			om.lathe(tilt, beret_prof, 24, a, {"ellip": Vector2(1.04, 0.96), "cap_bottom": true, "ao_bot": 0.78, "top_col": a.lightened(0.08)})
			# Dark leather inner headband tucked cleanly on crown.
			om.set_style(M.LEATHER, P.NONE, 6.0, a.darkened(0.35))
			om.torus(tilt.translated(Vector3(0.0, -0.08, 0.0)), 0.50, 0.045, 20, 8, a.darkened(0.38))
			# Cute curved felt stem on top.
			om.set_style(M.VELVET_FELT, P.NONE, 6.0, a.darkened(0.18))
			var stem := PackedVector3Array([Vector3(0.0, 0.31, 0.0), Vector3(0.02, 0.41, 0.01), Vector3(0.07, 0.48, 0.02)])
			var s_pts := PackedVector3Array()
			for sp in stem:
				s_pts.append(tilt * sp)
			om.tube_path(s_pts, PackedFloat32Array([0.042, 0.032, 0.020]), 8, a.darkened(0.18))

		"bow":
			# Sculpted lustrous satin double-loop ribbon bow perched neatly ahead of ears.
			var b_xf := Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0.0, 0.08, 0.24))
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			for sx: float in [-1.0, 1.0]:
				# Sculpted pinched ribbon loop (curved sheet loft).
				var loop_grid: Array = []
				for r_i in 9:
					var t := float(r_i) / 8.0
					var ang := lerpf(-PI * 0.42, PI * 0.42, t)
					var w_y := 0.28 * (0.45 + 0.55 * cos(ang))
					var row := PackedVector3Array()
					for c_i in 7:
						var u := float(c_i) / 6.0
						var loop_ang := u * TAU
						var rx_l := 0.50
						var rz_l := 0.14
						var px := sx * (0.08 + rx_l * (0.5 - 0.5 * cos(loop_ang)))
						var pz := sin(loop_ang) * rz_l * (0.35 + 0.65 * (0.5 - 0.5 * cos(loop_ang)))
						var py := sin(ang) * w_y * (0.38 + 0.62 * (0.5 - 0.5 * cos(loop_ang))) + 0.06 * (0.5 - 0.5 * cos(loop_ang))
						row.append(b_xf * Vector3(px, py, pz))
					loop_grid.append(row)
				om.wing_sheet(loop_grid, a, a.lightened(0.14), true, 0.028, 0.84)
				# Fluttering ribbon tail with V-notch feel.
				var t_pts := PackedVector3Array([
					b_xf * Vector3(sx * 0.08, -0.02, 0.02),
					b_xf * Vector3(sx * 0.24, -0.16, 0.06),
					b_xf * Vector3(sx * 0.36, -0.32, 0.02),
				])
				var t_nrm := PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
				om.ribbon_path(t_pts, t_nrm, PackedFloat32Array([0.14, 0.18, 0.20]), 0.025, a.darkened(0.05))
			# Pleated satin center knot + pearl pin.
			om.set_style(M.SATIN_SILK, P.NONE, 8.0, b)
			om.rounded_box(b_xf, Vector3(0.20, 0.24, 0.22), 0.07, b, 2)
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, Color.WHITE, 0.25)
			om.ellipsoid(b_xf.translated(Vector3(0.0, 0.0, 0.12)), Vector3(0.065, 0.065, 0.045), Color(1.0, 0.98, 0.94), 6, 10)

		"flower_crown":
			# Elliptical braided leafy vine nestled snugly onto crown fur with 8 sculpted 3D blossoms.
			var v_rx := hrx * 0.74
			var v_rz := hrz * 0.74
			var vine_pts := PackedVector3Array()
			var segs := 28
			for k in segs:
				var ang := TAU * float(k) / segs
				var lx := cos(ang) * v_rx
				var lz := sin(ang) * v_rz
				var ly := -0.24 + 0.05 * cos(ang * 2.0)
				vine_pts.append(Vector3(lx, ly, lz))
			om.set_style(M.CLOTH, P.NONE, 8.0, Color(0.25, 0.52, 0.22))
			om.tube_path(vine_pts, _const_radii(segs, 0.044), 8, Color(0.32, 0.62, 0.28), true)
			var cols := [a, b, a.lightened(0.28), Color(1.0, 0.97, 0.92)]
			var n_fl := 8
			for k in n_fl:
				var ang := TAU * float(k) / n_fl + PI * 0.5
				var pos := Vector3(cos(ang) * (v_rx + 0.025), -0.20 + 0.04 * cos(ang * 2.0), sin(ang) * (v_rz + 0.025))
				var out_d := Vector3(cos(ang) * 0.52, 0.86, sin(ang) * 0.52).normalized()
				om.petal_flower(Transform3D(_basis_y(out_d), pos), 0.22, 5, cols[k % cols.size()], Color(1.0, 0.88, 0.32), Color(0.32, 0.68, 0.30))

		"top_hat":
			# Dapper Victorian velvet top hat sized cleanly between ears with saddle brim & gold buckle.
			var cr := minf(gap_r * 0.98, 0.50)
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, a.lightened(0.1))
			# Rolled saddle-curved brim.
			var brim_prof := [
				Vector2(cr * 0.85, -0.05), Vector2(cr * 1.55, -0.05), Vector2(cr * 1.62, 0.0),
				Vector2(cr * 1.55, 0.045), Vector2(cr * 0.95, 0.02),
			]
			om.lathe(X, brim_prof, 24, a, {"wave_amp": 0.08, "wave_freq": 2.0, "wave_phase": 0.0, "ao_bot": 0.82})
			# Slightly hourglass-flared tall crown.
			var crown_prof := [
				Vector2(cr * 0.96, 0.0), Vector2(cr * 0.92, 0.35), Vector2(cr * 0.98, 0.78),
				Vector2(cr * 1.06, 1.05), Vector2(cr * 0.98, 1.08),
			]
			om.lathe(X, crown_prof, 22, a, {"cap_top": true, "cap_bottom": true, "top_col": a.lightened(0.08)})
			# Lustrous satin hatband + polished gold front buckle.
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			om.lathe(X, [Vector2(cr * 0.99, 0.03), Vector2(cr * 0.98, 0.24)], 22, b)
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.1)
			om.rounded_box(X.translated(Vector3(0.0, 0.135, cr * 1.0)), Vector3(0.22, 0.19, 0.055), 0.02, gold)
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			om.rounded_box(X.translated(Vector3(0.0, 0.135, cr * 1.01)), Vector3(0.12, 0.10, 0.06), 0.015, b.darkened(0.15))

		"chef_hat":
			# Crisp pleated white cotton toque sized cleanly between ears + billowy puff top.
			var cr := minf(gap_r * 1.05, 0.54)
			om.set_style(M.CLOTH, P.STITCHING, 6.0, a.darkened(0.12))
			om.lathe(X, [Vector2(cr, -0.06), Vector2(cr * 1.03, 0.36)], 20, a, {"cap_bottom": true, "ao_bot": 0.86})
			om.set_style(M.PLUSH_FUR, P.NONE, 7.0, a)
			for k in 6:
				var ang := TAU * float(k) / 6.0
				om.ellipsoid(X.translated(Vector3(cos(ang) * cr * 0.62, 0.56, sin(ang) * cr * 0.62)), Vector3(0.36, 0.34, 0.36), a, 7, 12, 0.06, float(k), 0.86)
			om.ellipsoid(X.translated(Vector3(0.0, 0.72, 0.0)), Vector3(0.42, 0.36, 0.42), a, 8, 14, 0.05, 9.0, 0.90)

		"cowboy_hat":
			# Stitched suede/leather cowboy hat with upturned saddle brim, pinched crown & gold sheriff star.
			om.set_style(M.LEATHER, P.STITCHING, 5.0, b)
			# Saddle brim: curls UP on left/right sides (ang = 0, PI) to clear ears!
			var brim_prof := [
				Vector2(0.55, -0.08), Vector2(1.18, -0.06), Vector2(1.30, 0.02),
				Vector2(1.22, 0.07), Vector2(0.60, 0.01),
			]
			om.lathe(X, brim_prof, 26, a, {"ellip": Vector2(1.06, 0.94), "wave_amp": 0.20, "wave_freq": 2.0, "wave_phase": 0.0, "ao_bot": 0.80})
			# Pinched cattleman crown (two side domes + central crease valley).
			om.set_style(M.LEATHER, P.NONE, 6.0, a.darkened(0.15))
			var cr := minf(gap_r * 1.15, 0.60)
			var crown_prof := [
				Vector2(cr, -0.04), Vector2(cr * 0.96, 0.30), Vector2(cr * 0.82, 0.62),
				Vector2(cr * 0.55, 0.72), Vector2(0.0, 0.62),
			]
			om.lathe(X, crown_prof, 22, a, {"ellip": Vector2(0.95, 1.12), "cap_bottom": true, "top_col": a.lightened(0.08)})
			# Braided leather hatband + shiny gold sheriff star in front.
			om.set_style(M.LEATHER, P.NONE, 8.0, b)
			om.torus(X.translated(Vector3(0.0, 0.07, 0.0)), cr * 0.98, 0.06, 22, 8, b, 0.0, TAU, Vector3(0.96, 1.1, 1.12))
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.15)
			om.star3d(X.translated(Vector3(0.0, 0.24, cr * 1.10)), 0.17, 0.075, 0.05, 5, gold)

		"sun_hat":
			# Braided woven straw sun hat with gently undulating wide floppy brim, satin ribbon & blossom.
			om.set_style(M.STRAW, P.NONE, 6.5, a.darkened(0.18))
			var brim_prof := [
				Vector2(0.64, -0.10), Vector2(1.22, -0.14), Vector2(1.48, -0.10),
				Vector2(1.46, -0.04), Vector2(0.68, -0.02),
			]
			om.lathe(X, brim_prof, 28, a, {"ellip": Vector2(1.04, 1.0), "wave_amp": 0.11, "wave_freq": 3.0, "wave_phase": 0.4, "ao_bot": 0.82, "u_rep": 3.0})
			var dome_prof := [
				Vector2(0.68, -0.08), Vector2(0.66, 0.16), Vector2(0.56, 0.38),
				Vector2(0.32, 0.50), Vector2(0.0, 0.53),
			]
			om.lathe(X, dome_prof, 22, a, {"cap_bottom": true, "u_rep": 2.0, "top_col": a.lightened(0.08)})
			# Flowing satin ribbon hatband + sculpted side flower.
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			om.lathe(X, [Vector2(0.70, -0.02), Vector2(0.69, 0.14)], 22, b)
			om.petal_flower(Transform3D(_basis_y(Vector3(0.65, 0.55, 0.52)), Vector3(0.56, 0.12, 0.44)), 0.24, 5, b, Color(1.0, 0.9, 0.35), Color(0.35, 0.68, 0.32))

		"pirate_hat":
			# Velvet bicorne captain's hat seated cleanly ON TOP of crown fur (zero fur bleed!),
			# braided gold trim, crisp 3D ivory Jolly Roger skull & crossbones, and side feather plume!
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, a.lightened(0.1))
			# Inner fitted velvet skullcap cleanly above crown fur.
			var cap_prof := [
				Vector2(0.66, -0.08), Vector2(0.68, 0.10), Vector2(0.56, 0.34),
				Vector2(0.28, 0.48), Vector2(0.0, 0.50),
			]
			om.lathe(X, cap_prof, 22, a, {"ellip": Vector2(0.95, 0.86), "cap_bottom": true, "ao_bot": 0.80})
			# Thick sculpted front & back upturned bicorne brim wings.
			for side: float in [1.0, -1.0]:
				var b_grid: Array = []
				var nu := 16
				var nv := 5
				for r_i in nv:
					var v := float(r_i) / (nv - 1)
					var row := PackedVector3Array()
					for c_i in nu:
						var u := lerpf(-1.0, 1.0, float(c_i) / (nu - 1))
						var px := u * 1.26
						var y_bot := -0.08 + 0.36 * u * u
						var y_top := y_bot + (0.76 * (1.0 - 0.82 * u * u) + 0.08)
						var py := lerpf(y_bot, y_top, v)
						var pz := side * (0.42 - 0.36 * u * u + 0.14 * v * (1.0 - u * u))
						row.append(Vector3(px, py, pz))
					b_grid.append(row)
				om.set_style(M.VELVET_FELT, P.NONE, 7.0, a)
				om.wing_sheet(b_grid, a.lightened(0.04 if side > 0.0 else 0.0), a.darkened(0.06), true, 0.055, 0.82)
				# Braided metallic gold piping along the top curved edge.
				var rim_pts := PackedVector3Array()
				for c_i in nu:
					var u := lerpf(-1.0, 1.0, float(c_i) / (nu - 1))
					var px := u * 1.27
					var y_bot := -0.08 + 0.36 * u * u
					var y_top := y_bot + (0.76 * (1.0 - 0.82 * u * u) + 0.09)
					var pz := side * (0.42 - 0.36 * u * u + 0.15 * (1.0 - u * u))
					rim_pts.append(Vector3(px, y_top, pz))
				om.set_style(M.METAL, P.NONE, 8.0, gold, 0.08)
				om.tube_path(rim_pts, _const_radii(nu, 0.042), 8, gold)
			# Crisp 3D ivory Jolly Roger emblem (skull + crossed bones) on front brim.
			var emb_z := 0.52
			var ivory := Color(0.98, 0.96, 0.90)
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, ivory)
			for s_bone: float in [-1.0, 1.0]:
				var bp := PackedVector3Array([
					Vector3(-0.22, 0.24 - s_bone * 0.12, emb_z),
					Vector3(0.22, 0.24 + s_bone * 0.12, emb_z),
				])
				om.tube_path(bp, PackedFloat32Array([0.026, 0.026]), 6, ivory)
			om.ellipsoid(X.translated(Vector3(0.0, 0.30, emb_z + 0.03)), Vector3(0.14, 0.14, 0.07), ivory, 6, 12)
			om.rounded_box(X.translated(Vector3(0.0, 0.19, emb_z + 0.02)), Vector3(0.13, 0.08, 0.06), 0.025, ivory)
			# Dark eye sockets on skull.
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color(0.08, 0.08, 0.10))
			for sx: float in [-1.0, 1.0]:
				om.ellipsoid(X.translated(Vector3(sx * 0.048, 0.30, emb_z + 0.09)), Vector3(0.032, 0.034, 0.02), Color(0.08, 0.08, 0.10), 4, 8)
			# Dashing curved plume feather tucked on the left side.
			om.set_style(M.FEATHER_HORN, P.NONE, 6.0, b.lightened(0.25))
			var pl_grid: Array = []
			for r_i in 8:
				var v := float(r_i) / 7.0
				var row := PackedVector3Array()
				var cx := 0.62 + v * 0.55 + sin(v * PI) * 0.12
				var cy := 0.28 + v * 0.62 - v * v * 0.24
				var cz := -0.05 - v * 0.35
				var fw := 0.16 * sin(v * PI * 0.92 + 0.15)
				for c_i in 5:
					var u := lerpf(-1.0, 1.0, float(c_i) / 4.0)
					row.append(Vector3(cx + u * fw * 0.4, cy + u * fw * 0.2, cz + u * fw))
				pl_grid.append(row)
			om.wing_sheet(pl_grid, b, b.lightened(0.25), true, 0.016, 0.90)

		"wizard_hat", "witch_hat":
			# Plush velvet pointed hat with wide gently wavy brim, crooked S-bent spire,
			# satin hatband + metallic buckle + twinkling gold stars!
			var is_wiz := shape == "wizard_hat"
			var brim_r := 1.10 if is_wiz else 1.28
			om.set_style(M.VELVET_FELT, P.STARS_MOONS if is_wiz else P.STITCHING, 4.5, b, 0.55 if is_wiz else 0.0, 0.9)
			var brim_prof := [
				Vector2(0.56, -0.06), Vector2(brim_r * 0.78, -0.09), Vector2(brim_r, -0.04),
				Vector2(brim_r * 0.96, 0.02), Vector2(0.60, 0.03),
			]
			om.lathe(X, brim_prof, 26, a, {"wave_amp": 0.07, "wave_freq": 3.0, "wave_phase": 0.5, "ao_bot": 0.80, "u_rep": 2.0})
			var spire_prof := [
				Vector2(0.60, -0.02), Vector2(0.52, 0.34), Vector2(0.38, 0.74),
				Vector2(0.22, 1.18), Vector2(0.08, 1.56), Vector2(0.0, 1.72),
			]
			var bend := Vector2(0.34, -0.18) if is_wiz else Vector2(0.52, -0.22)
			om.lathe(X, spire_prof, 22, a, {"bend": bend, "cap_bottom": true, "u_rep": 2.0, "top_col": a.lightened(0.10)})
			# Satin hatband + polished gold buckle.
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			om.lathe(X, [Vector2(0.61, 0.02), Vector2(0.57, 0.20)], 22, b)
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.15)
			om.rounded_box(X.translated(Vector3(0.0, 0.11, 0.60)), Vector3(0.24, 0.20, 0.06), 0.02, gold)
			# 3D metallic stars pinned along the spire.
			if is_wiz:
				om.set_style(M.METAL, P.NONE, 6.0, b, 0.35)
				for k in 4:
					var ang := TAU * float(k) / 4.0 + 0.4
					var t := 0.25 + float(k) * 0.18
					var rr := lerpf(0.52, 0.18, t)
					var sp := Vector3(cos(ang) * rr + bend.x * t * t, 0.28 + t * 1.15, sin(ang) * rr + bend.y * t * t)
					var b_s := Basis(Vector3.UP, -ang + PI * 0.5)
					om.star3d(Transform3D(b_s, sp), 0.11, 0.048, 0.035, 5, gold)

		"crown":
			# Regal metallic royal crown sized cleanly between ears with plush velvet inner cap,
			# beaded gold rims, 6 pointed fleur arches, iridescent pearls & faceted cut gems!
			var cr := clampf(float(p.ear_gap) * 1.02, 0.36, 0.56)
			# Plush deep velvet inner cushion cap.
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, Color(0.58, 0.08, 0.18))
			om.lathe(X, [Vector2(cr * 0.90, -0.02), Vector2(cr * 0.86, 0.18), Vector2(cr * 0.52, 0.32), Vector2(0.0, 0.36)], 18, Color(0.58, 0.08, 0.18), {"cap_bottom": true})
			# Polished metallic crown band + lower & upper beaded rims.
			om.set_style(M.METAL, P.GOLD_TRIM, 6.0, a.lightened(0.25), 0.12)
			om.lathe(X, [Vector2(cr * 0.96, -0.04), Vector2(cr * 1.0, 0.04), Vector2(cr * 1.04, 0.24), Vector2(cr * 0.96, 0.24), Vector2(cr * 0.92, -0.04)], 24, a)
			om.set_style(M.METAL, P.NONE, 6.0, a.lightened(0.18), 0.12)
			om.torus(X.translated(Vector3(0.0, -0.02, 0.0)), cr * 0.99, 0.036, 24, 8, a.lightened(0.12))
			om.torus(X.translated(Vector3(0.0, 0.23, 0.0)), cr * 1.03, 0.030, 24, 8, a.lightened(0.12))
			# 6 sculpted pointed arches topped with lustrous pearls + faceted rubies on band.
			for k in 6:
				var ang := TAU * float(k) / 6.0 + PI * 0.5
				var p_base := Vector3(cos(ang) * cr * 1.02, 0.22, sin(ang) * cr * 1.02)
				var spire_h := 0.44 if (k % 2 == 0) else 0.32
				om.set_style(M.METAL, P.NONE, 6.0, a, 0.12)
				om.lathe(Transform3D(Basis.IDENTITY, p_base), [Vector2(0.12, 0.0), Vector2(0.075, spire_h * 0.55), Vector2(0.02, spire_h)], 6, a)
				om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.22)
				om.ellipsoid(X.translated(p_base + Vector3(0.0, spire_h + 0.045, 0.0)), Vector3(0.068, 0.068, 0.068), b, 6, 10)
				# Faceted ruby/sapphire gem inlaid on band.
				var g_pos := Vector3(cos(ang) * (cr * 1.05), 0.10, sin(ang) * (cr * 1.05))
				var g_col := Color(0.92, 0.16, 0.34) if (k % 2 == 0) else Color(0.28, 0.62, 1.0)
				om.gem(Transform3D(_basis_y(Vector3(cos(ang), 0.0, sin(ang))), g_pos), 0.085 if k == 0 else 0.065, 0.055, 6, g_col)

		"tiara":
			# Delicate arched silver/gold filigree princess tiara curving across front crown ahead of ears.
			var tr := clampf(hrx * 0.72, 0.62, 0.85)
			om.set_style(M.METAL, P.NONE, 6.0, a.lightened(0.2), 0.15)
			# Swept front arch band.
			om.torus(X.translated(Vector3(0.0, -0.06, 0.06)), tr, 0.032, 22, 8, a, 0.18, PI - 0.18, Vector3(1.0, 1.0, 0.85))
			# Graduated filigree scroll peaks across the front.
			for k in 5:
				var u := lerpf(-1.0, 1.0, float(k) / 4.0)
				var ang := PI * 0.5 + u * 0.92
				var peak_h := 0.36 * (1.0 - 0.55 * u * u)
				var p_b := Vector3(cos(ang) * tr, -0.04, 0.06 + sin(ang) * tr * 0.85)
				var out_n := Vector3(cos(ang), 0.0, sin(ang)).normalized()
				var arch_pts := PackedVector3Array([
					p_b - out_n.cross(Vector3.UP) * 0.11,
					p_b + Vector3(0.0, peak_h, 0.0) + out_n * 0.02,
					p_b + out_n.cross(Vector3.UP) * 0.11,
				])
				om.set_style(M.METAL, P.NONE, 6.0, a, 0.15)
				om.tube_path(arch_pts, PackedFloat32Array([0.024, 0.030, 0.024]), 7, a)
				om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.30)
				if k == 2:
					om.gem(Transform3D(_basis_y(out_n), p_b + Vector3(0.0, peak_h * 0.62, 0.04)), 0.12, 0.07, 8, Color(0.65, 0.88, 1.0))
					om.ellipsoid(X.translated(p_b + Vector3(0.0, peak_h + 0.05, 0.02)), Vector3(0.06, 0.06, 0.06), b, 6, 10)
				else:
					om.ellipsoid(X.translated(p_b + Vector3(0.0, peak_h + 0.03, 0.02)), Vector3(0.048, 0.048, 0.048), b, 5, 8)

		"bunny_ears":
			# Plush velvet headband arch + tall sculpted curved bunny ears (one playfully flopped!).
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, a)
			om.torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, -0.62, -0.02)), hrx * 0.88, 0.055, 22, 8, a, 0.25, PI - 0.25)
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
			# Tiny satin bow at center of headband.
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			om.ellipsoid(X.translated(Vector3(-0.12, 0.04, 0.06)), Vector3(0.12, 0.08, 0.05), b, 5, 8)
			om.ellipsoid(X.translated(Vector3(0.12, 0.04, 0.06)), Vector3(0.12, 0.08, 0.05), b, 5, 8)
			om.ellipsoid(X.translated(Vector3(0.0, 0.04, 0.08)), Vector3(0.06, 0.06, 0.05), a, 4, 8)

		"antlers":
			# Organic smoothly curved branching 3-tine antlers; neon-glowing crystal tips on bright colorways!
			var is_neon := str(item.get("id", "")) != "antlers_peach"
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, a.darkened(0.25))
			om.torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, -0.64, -0.02)), hrx * 0.86, 0.048, 22, 8, a.darkened(0.25), 0.30, PI - 0.30)
			for sx: float in [-1.0, 1.0]:
				var main_pts := PackedVector3Array([
					Vector3(sx * 0.30, 0.0, -0.04),
					Vector3(sx * 0.48, 0.28, -0.06),
					Vector3(sx * 0.72, 0.62, 0.02),
					Vector3(sx * 0.84, 0.98, 0.14),
				])
				var main_r := PackedFloat32Array([0.082, 0.068, 0.052, 0.024])
				om.set_style(M.FEATHER_HORN, P.NONE, 6.0, a.lightened(0.2), 0.35 if is_neon else 0.0)
				om.tube_path(main_pts, main_r, 8, a)
				# 3 organic curving tines per antler.
				var tines := [
					[main_pts[1], main_pts[1] + Vector3(sx * 0.12, 0.24, 0.22)],
					[main_pts[2], main_pts[2] + Vector3(sx * 0.30, 0.28, 0.04)],
					[main_pts[2].lerp(main_pts[3], 0.5), main_pts[3] + Vector3(-sx * 0.14, 0.18, 0.08)],
				]
				for t_pair in tines:
					var p0: Vector3 = t_pair[0]
					var p1: Vector3 = t_pair[1]
					var pm := p0.lerp(p1, 0.5) + Vector3(0.0, 0.06, 0.04)
					om.tube_path(PackedVector3Array([p0, pm, p1]), PackedFloat32Array([0.048, 0.034, 0.016]), 6, a.lightened(0.08))
					if is_neon:
						om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.75)
						om.ellipsoid(X.translated(p1), Vector3(0.045, 0.045, 0.045), b, 5, 8)
						om.set_style(M.FEATHER_HORN, P.NONE, 6.0, a.lightened(0.2), 0.35)
				if is_neon:
					om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.85)
					om.ellipsoid(X.translated(main_pts[3]), Vector3(0.06, 0.06, 0.06), b, 5, 8)

		"halo":
			# Floating golden halo cleanly ABOVE actual ear tips + translucent aura + tiny 3D stars.
			var hy := maxf(float(p.ear_top) + 0.34, 0.68)
			om.set_style(M.METAL, P.NONE, 6.0, a.lightened(0.25), 0.65)
			om.torus(X.translated(Vector3(0.0, hy, -0.02)), 0.58, 0.055, 28, 10, a)
			# Soft luminous translucent halo aura.
			om.set_style(T.HALO_AURA, P.NONE, 4.0, b, 0.8, 0.0, true)
			om.torus(X.translated(Vector3(0.0, hy, -0.02)), 0.58, 0.12, 24, 8, a.lightened(0.3))
			# 6 tiny faceted golden stars orbiting the halo.
			om.set_style(M.METAL, P.NONE, 6.0, b, 0.75)
			for k in 6:
				var ang := TAU * float(k) / 6.0
				var sp := Vector3(cos(ang) * 0.72, hy + 0.04 * sin(float(k) * 2.1), -0.02 + sin(ang) * 0.72)
				om.star3d(Transform3D(Basis(Vector3.UP, -ang + PI * 0.5), sp), 0.075, 0.032, 0.025, 5, b)

		"propeller":
			# Multi-panel stitched cotton beanie cap with ear cutouts, glossy hub & twisted airfoil blades!
			om.set_style(M.CLOTH, P.STITCHING, 6.0, b)
			var cap_prof := [
				Vector2(0.84, -0.26), Vector2(0.86, -0.10), Vector2(0.76, 0.12),
				Vector2(0.52, 0.28), Vector2(0.22, 0.38), Vector2(0.0, 0.40),
			]
			om.lathe(X, cap_prof, 24, a, {"ellip": ellip, "ear_cutouts": ear_cut, "cap_bottom": true, "u_rep": 2.0})
			om.set_style(M.CLOTH, P.NONE, 8.0, b)
			om.lathe(X, [Vector2(0.86, -0.27), Vector2(0.87, -0.16)], 24, b, {"ellip": ellip, "ear_cutouts": ear_cut})
			# Glossy enamel hub dome & metallic shaft.
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b)
			om.ellipsoid(X.translated(Vector3(0.0, 0.42, 0.0)), Vector3(0.14, 0.09, 0.14), b, 6, 12)
			om.set_style(M.METAL, P.NONE, 6.0, Color(0.85, 0.88, 0.92))
			om.lathe(X, [Vector2(0.038, 0.46), Vector2(0.034, 0.66)], 10, Color(0.82, 0.85, 0.90), {"cap_top": true})
			# Twisted aerodynamic airfoil propeller blades.
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b)
			for k in 2:
				var by := Basis(Vector3.UP, float(k) * PI + 0.35) * Basis(Vector3.RIGHT, 0.22)
				om.ellipsoid(Transform3D(by, by * Vector3(0.34, 0.0, 0.0) + Vector3(0.0, 0.62, 0.0)), Vector3(0.34, 0.028, 0.105), b if k == 0 else a.lightened(0.25), 5, 10)
			om.ellipsoid(X.translated(Vector3(0.0, 0.65, 0.0)), Vector3(0.075, 0.06, 0.075), Color(0.95, 0.25, 0.28), 5, 10)

		"viking":
			# Forged brushed steel/gold spangenhelm with riveted cross-straps, ear arches & swept curved horns!
			om.set_style(M.METAL, P.NONE, 7.0, a.lightened(0.2))
			var helm_prof := [
				Vector2(0.85, -0.26), Vector2(0.86, -0.06), Vector2(0.78, 0.18),
				Vector2(0.56, 0.42), Vector2(0.24, 0.56), Vector2(0.0, 0.60),
			]
			om.lathe(X, helm_prof, 24, a, {"ellip": ellip, "ear_cutouts": ear_cut, "cap_bottom": true, "ao_bot": 0.82})
			# Riveted metallic brow band + cross crown straps.
			om.set_style(M.METAL, P.GOLD_TRIM, 7.0, b, 0.06)
			om.lathe(X, [Vector2(0.88, -0.28), Vector2(0.89, -0.13)], 24, b, {"ellip": ellip, "ear_cutouts": ear_cut})
			for k in 10:
				var ang := TAU * float(k) / 10.0
				om.ellipsoid(X.translated(Vector3(cos(ang) * 0.89 * ellip.x, -0.20, sin(ang) * 0.89 * ellip.y)), Vector3(0.038, 0.038, 0.038), b.lightened(0.2), 4, 6)
			# Sweeping curved ivory Viking horns with metallic ferrules!
			var ivory := Color(0.98, 0.94, 0.84)
			for sx: float in [-1.0, 1.0]:
				var h_pts := PackedVector3Array([
					Vector3(sx * 0.70 * ellip.x, 0.02, 0.02),
					Vector3(sx * 1.05 * ellip.x, 0.16, 0.10),
					Vector3(sx * 1.24 * ellip.x, 0.48, 0.24),
					Vector3(sx * 1.12 * ellip.x, 0.84, 0.34),
				])
				om.set_style(M.METAL, P.NONE, 6.0, b)
				om.tube_path(PackedVector3Array([h_pts[0], h_pts[0].lerp(h_pts[1], 0.35)]), PackedFloat32Array([0.165, 0.155]), 10, b)
				om.set_style(M.FEATHER_HORN, P.NONE, 7.0, Color(0.35, 0.28, 0.22))
				om.tube_path(h_pts, PackedFloat32Array([0.145, 0.115, 0.072, 0.015]), 10, ivory)

		"headphones":
			# Stylish studio over-ear headphones: cushioned TOP-HALF arch (never under chin!) + plush earcups!
			var arch_r := hrx * 0.96 + 0.06
			var cup_y := -0.64
			# Outer glossy arch + inner leather cushion pad.
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, a)
			om.torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, cup_y, 0.0)), arch_r, 0.072, 26, 10, a, 0.12, PI - 0.12, Vector3(1.0, 0.82, 0.72))
			om.set_style(M.LEATHER, P.NONE, 7.0, b)
			om.torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, cup_y, 0.0)), arch_r - 0.045, 0.048, 22, 8, b, 0.35, PI - 0.35, Vector3(1.0, 0.78, 0.72))
			# Metallic slider yokes + plush circular earcups resting gently at temples.
			for sx: float in [-1.0, 1.0]:
				var cup_c := Vector3(sx * (arch_r + 0.02), cup_y, 0.0)
				om.set_style(M.METAL, P.NONE, 6.0, Color(0.84, 0.86, 0.90))
				om.tube_path(PackedVector3Array([cup_c + Vector3(0.0, 0.24, 0.0), cup_c + Vector3(0.0, 0.04, 0.0)]), PackedFloat32Array([0.036, 0.036]), 8, Color(0.84, 0.86, 0.90))
				# Soft leather ear cushion ring.
				om.set_style(M.LEATHER, P.NONE, 7.0, b)
				om.torus(Transform3D(Basis(Vector3.BACK, PI * 0.5), cup_c - Vector3(sx * 0.04, 0.0, 0.0)), 0.24, 0.085, 18, 10, b.darkened(0.08))
				# Glossy outer earcup dome + metallic accent ring.
				om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, a)
				om.ellipsoid(X.translated(cup_c + Vector3(sx * 0.07, 0.0, 0.0)), Vector3(0.11, 0.28, 0.28), a, 8, 16)
				om.set_style(M.METAL, P.NONE, 6.0, b, 0.1)
				om.torus(Transform3D(Basis(Vector3.BACK, PI * 0.5), cup_c + Vector3(sx * 0.14, 0.0, 0.0)), 0.16, 0.025, 16, 6, b)

		"santa_hat":
			# Cozy plush velvet Santa cap with billowy sherpa cuff, gracefully drooping curved tail & pom!
			om.set_style(M.VELVET_FELT, P.NONE, 7.0, a.lightened(0.08))
			var santa_prof := [
				Vector2(0.76, -0.14), Vector2(0.72, 0.16), Vector2(0.54, 0.52),
				Vector2(0.32, 0.86), Vector2(0.12, 1.12), Vector2(0.0, 1.22),
			]
			var s_bend := Vector2(0.68, -0.12)
			om.lathe(X, santa_prof, 22, a, {"ellip": Vector2(hrx * 0.84, hrz * 0.84), "bend": s_bend, "cap_bottom": true})
			# Thick billowy fluffy sherpa fur cuff with subtle ear relief.
			om.set_style(M.PLUSH_FUR, P.NONE, 8.0, b)
			var cuff_prof := [
				Vector2(0.74, -0.28), Vector2(0.86, -0.24), Vector2(0.88, -0.12),
				Vector2(0.84, 0.0), Vector2(0.72, 0.02),
			]
			om.lathe(X, cuff_prof, 24, b, {"ellip": Vector2(hrx * 0.86, hrz * 0.86), "ear_cutouts": ear_cut, "ao_bot": 0.86})
			# Big cuddly pom-pom at the drooping tip.
			om.ellipsoid(X.translated(Vector3(s_bend.x + 0.04, 1.16, s_bend.y)), Vector3(0.22, 0.21, 0.22), b, 8, 14, 0.15, 3.1)

		_:
			om.set_style(M.VELVET_FELT, P.NONE, 6.0, a)
			om.ellipsoid(X, Vector3(0.5, 0.4, 0.5), a)


# ---------------------------------------------------------------------------
# SLOT 2: FACE (8 shapes) — origin strictly ahead of eye_front_z, units = Rh
# ---------------------------------------------------------------------------

static func _build_face(om: OutfitMesh, shape: String, a: Color, b: Color, p: Dictionary) -> void:
	var dx: float = float(p.eye_dx)
	var er: float = float(p.eye_r)
	var hrx: float = float(p.head_rx)
	var ear_z: float = float(p.ear_z)
	var curve_r := maxf(hrx * 1.16, 0.95)
	var lens_cx := maxf(dx + 0.035, 0.36)
	var gold := Color(1.0, 0.84, 0.34)

	match shape:
		"round_glasses", "sunglasses", "heart_glasses", "star_glasses", "monocle":
			var is_sun := shape == "sunglasses"
			var is_mono := shape == "monocle"
			var is_heart := shape == "heart_glasses"
			var is_star := shape == "star_glasses"
			var sides: Array[float] = [-1.0, 1.0]
			if is_mono:
				sides = [1.0]

			# Strictly clamp lens half-width so inner edges NEVER collide across x = 0!
			var max_inner := maxf(lens_cx - 0.062, 0.18)
			var rx_lens: float
			var ry_lens: float
			if is_heart:
				rx_lens = minf(er * 1.04, max_inner / 1.06)
				ry_lens = rx_lens
			elif is_star:
				rx_lens = minf(er * 0.92, max_inner / 1.24)
				ry_lens = rx_lens
			elif is_sun:
				rx_lens = minf(er * 1.14, max_inner)
				ry_lens = rx_lens * 0.86
			else:
				rx_lens = minf(er * 1.10, max_inner)
				ry_lens = rx_lens * 0.96

			var rim_mat := M.METAL if (is_mono or shape == "round_glasses") else M.GLOSS_ENAMEL
			var rim_r := 0.038 if (shape == "round_glasses" or is_mono) else 0.048
			var y_off := 0.045 if is_heart else 0.01

			for sx in sides:
				var cx := sx * lens_cx
				var n_pts := 36 if not is_star else 40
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
						var rr := rx_lens * lerpf(0.58, 1.22, pow(0.5 + 0.5 * cos(t * 5.0), 2.2))
						o = Vector2(cos(ang), sin(ang)) * rr
					elif is_sun:
						# Stylish softly squared wayfarer/cat-eye silhouette.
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

				# Curved translucent glass lens with planar (x, y) UVs for a clean straight diagonal sheen!
				var lens_style := T.SUNGLASSES_LENS if is_sun else T.CLEAR_LENS
				var lens_col := Color(0.10, 0.11, 0.16) if is_sun else (a.lerp(Color(0.86, 0.94, 1.0), 0.72))
				om.set_style(lens_style, P.NONE, 4.0, b if is_sun else Color(0.9, 0.96, 1.0), 0.0, 0.0, true)
				var c_center := _face_wrap(cx, y_off, 0.035, curve_r)
				var lens_n := Vector3(cx / curve_r, 0.0, 1.0).normalized()
				var ic := om.add_vertex(c_center, lens_n, Vector2(0.5, 0.5), lens_col, Vector3.RIGHT, 1.0)
				var segs_l := 24
				var ring_idx := PackedInt32Array()
				for c_i in segs_l:
					var idx := int(round(float(c_i) / segs_l * n_pts)) % n_pts
					var o2: Vector2 = outline_2d[idx] * 0.96
					var p_v := _face_wrap(cx + o2.x, y_off + o2.y, 0.016, curve_r)
					var u_p := clampf(o2.x / maxf(rx_lens * 1.15, 0.1) * 0.5 + 0.5, 0.0, 1.0)
					var v_p := clampf(o2.y / maxf(ry_lens * 1.15, 0.1) * 0.5 + 0.5, 0.0, 1.0)
					ring_idx.append(om.add_vertex(p_v, lens_n, Vector2(u_p, v_p), lens_col, Vector3.RIGHT, 1.0))
				for c_i in segs_l:
					om.add_tri(ic, ring_idx[c_i], ring_idx[(c_i + 1) % segs_l], lens_n)

				# Outer metallic corner hinge rivet & monocle chain.
				if is_mono:
					om.set_style(M.METAL, P.NONE, 6.0, b, 0.12)
					# Decorative top scroll bead + graceful catenary gold chain curving over cheek fur!
					om.ellipsoid(Transform3D(Basis.IDENTITY, _face_wrap(cx, y_off + ry_lens + 0.04, 0.03, curve_r)), Vector3(0.055, 0.045, 0.04), b, 5, 8)
					var ch_pts := PackedVector3Array()
					var ch_start := _face_wrap(cx + rx_lens, y_off - 0.04, 0.02, curve_r)
					for k in 10:
						var t := float(k) / 9.0
						var px := lerpf(ch_start.x, hrx + 0.06, pow(t, 0.65))
						var py := ch_start.y - t * 0.95 - sin(t * PI) * 0.12
						var pz := lerpf(ch_start.z, -0.58, t * t)
						ch_pts.append(Vector3(px, py, pz))
					om.tube_path(ch_pts, _const_radii(10, 0.016), 6, b)
				else:
					# Sleek outer hinge + smoothly curved ear-hooking temple arm hugging temple fur!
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
				# Arched keyhole nose bridge cleanly clearing the nose!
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
			# Curved contoured pebbled leather teardrop eye patch + skull-conforming beveled leather strap!
			var cx := dx + 0.02
			var pr := er * 1.24
			om.set_style(M.LEATHER, P.STITCHING, 6.0, a.lightened(0.32))
			var p_grid: Array = []
			for r_i in 7:
				var frac := float(r_i) / 6.0
				var row := PackedVector3Array()
				for c_i in 17:
					var ang := TAU * float(c_i) / 16.0
					# Shield/teardrop contour: slightly wider on top, tapered smoothly below.
					var w_mod := 1.0 + 0.14 * sin(ang)
					var ox := cos(ang) * pr * w_mod * frac
					var oy := sin(ang) * pr * 0.94 * frac
					var bulge := (1.0 - frac * frac) * 0.08
					row.append(_face_wrap(cx + ox, oy, 0.03 + bulge, curve_r))
				p_grid.append(row)
			om.wing_sheet(p_grid, a, a.darkened(0.1), true, 0.042, 0.86)
			# Tiny polished gold grommet studs at strap attach points.
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.12)
			for s_pt in [Vector2(-0.78, 0.56), Vector2(0.84, 0.18)]:
				var sp := _face_wrap(cx + (s_pt as Vector2).x * pr, (s_pt as Vector2).y * pr, 0.075, curve_r)
				om.ellipsoid(Transform3D(Basis.IDENTITY, sp), Vector3(0.042, 0.042, 0.03), gold, 5, 8)
			# Skull-conforming beveled leather strap angled steeply ABOVE the uncovered left eye!
			om.set_style(M.LEATHER, P.STITCHING, 8.0, a.lightened(0.25))
			var strap := _skull_strap_pts(p, -0.48, 0.22, 0.0, TAU, 36, 0.045)
			om.ribbon_path(strap.pts, strap.nrms, _const_radii(37, 0.075), 0.026, a.lightened(0.06), true)

		"goggles":
			# Steampunk/aviator brushed brass lens cups + stitched leather cushions + clear glass + skull strap!
			var max_inner := maxf(lens_cx - 0.055, 0.20)
			var gr := minf(er * 1.12, max_inner)
			for sx: float in [-1.0, 1.0]:
				var cx := sx * lens_cx
				var c_pt := _face_wrap(cx, 0.02, 0.04, curve_r)
				var face_out := Vector3(cx / curve_r, 0.0, 1.0).normalized()
				var cup_xf := Transform3D(_basis_y(face_out), c_pt)
				# Padded stitched leather cushion hugging eye socket.
				om.set_style(M.LEATHER, P.NONE, 7.0, b)
				om.torus(cup_xf.translated_local(Vector3(0.0, -0.06, 0.0)), gr * 1.04, 0.065, 22, 8, b.darkened(0.18))
				# Deep brushed metallic lens barrel + outer bezel ring.
				om.set_style(M.METAL, P.NONE, 6.0, a.lightened(0.15), 0.08)
				var cup_prof := [
					Vector2(gr * 1.05, -0.04), Vector2(gr * 1.05, 0.14), Vector2(gr * 0.92, 0.16),
					Vector2(gr * 0.88, 0.10), Vector2(gr * 0.90, -0.04),
				]
				om.lathe(cup_xf, cup_prof, 22, a)
				# Recessed translucent aviator glass lens with planar UVs (clean diagonal sheen).
				om.set_style(T.CLEAR_LENS, P.NONE, 4.0, Color(0.85, 0.95, 1.0), 0.0, 0.0, true)
				var gl_n := (cup_xf.basis * Vector3.UP).normalized()
				var gl_c := om.add_vertex(cup_xf * Vector3(0.0, 0.13, 0.0), gl_n, Vector2(0.5, 0.5), Color(0.75, 0.92, 1.0), cup_xf.basis * Vector3.RIGHT, 1.0)
				var gl_ring := PackedInt32Array()
				for c_i in 18:
					var ang := TAU * float(c_i) / 18.0
					var lp := Vector3(cos(ang) * gr * 0.90, 0.11, sin(ang) * gr * 0.90)
					gl_ring.append(om.add_vertex(cup_xf * lp, gl_n, Vector2(cos(ang) * 0.5 + 0.5, sin(ang) * 0.5 + 0.5), Color(0.75, 0.92, 1.0), cup_xf.basis * Vector3.RIGHT, 1.0))
				for c_i in 18:
					om.add_tri(gl_c, gl_ring[c_i], gl_ring[(c_i + 1) % 18], gl_n)
			# Hinged leather nose bridge strap.
			om.set_style(M.LEATHER, P.STITCHING, 6.0, a)
			var nb_pts := PackedVector3Array([
				_face_wrap(-lens_cx + gr * 0.95, 0.02, 0.08, curve_r),
				_face_wrap(0.0, 0.05, 0.12, curve_r),
				_face_wrap(lens_cx - gr * 0.95, 0.02, 0.08, curve_r),
			])
			om.ribbon_path(nb_pts, PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK]), _const_radii(3, 0.11), 0.032, b)
			# Skull-conforming thick elastic/leather head strap around the sides & back!
			om.set_style(M.LEATHER, P.STITCHING, 8.0, a)
			var g_strap := _skull_strap_pts(p, 0.0, -0.02, 0.42, TAU - 0.42, 30, 0.048)
			om.ribbon_path(g_strap.pts, g_strap.nrms, _const_radii(31, 0.17), 0.035, b, false)
			# Metallic side buckle on the strap.
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.08)
			var bk_p: Vector3 = (g_strap.pts as PackedVector3Array)[8]
			var bk_n: Vector3 = (g_strap.nrms as PackedVector3Array)[8]
			om.rounded_box(Transform3D(_basis_y(bk_n), bk_p + bk_n * 0.02), Vector3(0.10, 0.045, 0.21), 0.015, gold)

		"mask":
			# Sculpted curved superhero domino mask with TRUE OPEN eye cutouts so cat's animated eyes shine through!
			var max_inner := maxf(lens_cx - 0.055, 0.20)
			var eye_hole_rx := minf(er * 0.96, max_inner * 0.88)
			var eye_hole_ry := eye_hole_rx * 0.84
			om.set_style(M.VELVET_FELT, P.GOLD_TRIM, 6.0, b, 0.04)
			# Build two sculpted rings around the left and right eyes, flared into pointed cat-wing tips at temples!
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
						# Inner contour = clean almond eye cutout; outer contour = heroic flared domino mask!
						var ix := ca * eye_hole_rx
						var iy := sa * eye_hole_ry
						var outer_boost := 1.0 + 0.52 * maxf(0.0, ca * sx) + 0.25 * maxf(0.0, sa)
						var wing_up := 0.22 * pow(maxf(0.0, ca * sx), 2.0)
						var ox := ca * eye_hole_rx * (1.42 * outer_boost)
						var oy := sa * eye_hole_ry * 1.50 + wing_up
						var px := cx + lerpf(ix, ox, v)
						# Clamp inner overlap neatly at x = 0 so left & right halves meet cleanly on bridge!
						if sx > 0.0:
							px = maxf(px, 0.0)
						else:
							px = minf(px, 0.0)
						var py := 0.01 + lerpf(iy, oy, v)
						row.append(_face_wrap(px, py, 0.035 + (1.0 - v) * 0.015, curve_r))
					m_grid.append(row)
				om.wing_sheet(m_grid, a, b, true, 0.038, 0.88)
			# Contoured rear tie-band + fluttering hero tie tails behind the head!
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			var m_strap := _skull_strap_pts(p, 0.0, 0.04, 0.55, TAU - 0.55, 26, 0.042)
			om.ribbon_path(m_strap.pts, m_strap.nrms, _const_radii(27, 0.085), 0.022, a.darkened(0.08), false)
			var back_knot: Vector3 = (m_strap.pts as PackedVector3Array)[13]
			om.ellipsoid(Transform3D(Basis.IDENTITY, back_knot), Vector3(0.09, 0.07, 0.07), b, 5, 8)
			for sx: float in [-1.0, 1.0]:
				var tail_pts := PackedVector3Array([
					back_knot,
					back_knot + Vector3(sx * 0.22, -0.14, -0.22),
					back_knot + Vector3(sx * 0.36, -0.32, -0.44),
				])
				om.ribbon_path(tail_pts, PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP]), PackedFloat32Array([0.09, 0.11, 0.13]), 0.018, b)

		_:
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, b)
			om.ellipsoid(Transform3D.IDENTITY, Vector3(0.3, 0.3, 0.1), a)


# ---------------------------------------------------------------------------
# SLOT 3: NECK (7 shapes) — tilted perpendicular to neck_axis, units = Rh
# ---------------------------------------------------------------------------

static func _build_neck(om: OutfitMesh, shape: String, a: Color, b: Color, p: Dictionary) -> void:
	var X := Transform3D.IDENTITY
	var rx: float = float(p.neck_rx)
	var rz: float = float(p.neck_rz)
	var gold := Color(1.0, 0.82, 0.28)

	match shape:
		"bow_tie":
			# Snug stitched collar band + dapper pleated satin butterfly bow tie resting on front throat fur!
			om.set_style(M.LEATHER, P.STITCHING, 7.0, b)
			om.torus(X, 1.0, 0.062, 24, 8, a.darkened(0.18), 0.0, TAU, Vector3(rx, 1.15, rz))
			var bow_c := Vector3(0.0, 0.0, rz + 0.06)
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			for sx: float in [-1.0, 1.0]:
				var w_grid: Array = []
				for r_i in 7:
					var v := lerpf(-1.0, 1.0, float(r_i) / 6.0)
					var row := PackedVector3Array()
					for c_i in 7:
						var u := float(c_i) / 6.0
						var px := sx * (0.06 + u * 0.44)
						var h_wing := lerpf(0.08, 0.25, u) * (1.0 - 0.12 * u * u)
						var py := v * h_wing
						var pleat := sin(v * PI * 2.0) * 0.025 * (1.0 - u * 0.5)
						var pz := bow_c.z + 0.03 * sin(u * PI) - u * u * 0.08 + pleat
						row.append(Vector3(px, py, pz))
					w_grid.append(row)
				om.wing_sheet(w_grid, a, a.lightened(0.12), true, 0.036, 0.85)
			om.set_style(M.SATIN_SILK, P.NONE, 8.0, b)
			om.rounded_box(X.translated(bow_c + Vector3(0.0, 0.0, 0.02)), Vector3(0.16, 0.20, 0.12), 0.04, b)

		"bell_collar":
			# Stitched leather pet collar + metallic buckle & D-ring + sculpted golden jingle bell!
			om.set_style(M.LEATHER, P.STITCHING, 8.0, b)
			var col_prof := [
				Vector2(0.97, -0.095), Vector2(1.03, -0.085), Vector2(1.04, 0.085),
				Vector2(0.97, 0.095), Vector2(0.95, 0.0), Vector2(0.97, -0.095),
			]
			om.lathe(X, col_prof, 26, a, {"ellip": Vector2(rx, rz), "u_rep": 3.0})
			# Metallic buckle at back & D-ring + sculpted spherical gold jingle bell in front!
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.12)
			om.rounded_box(X.translated(Vector3(0.0, 0.0, -rz - 0.03)), Vector3(0.22, 0.22, 0.06), 0.02, gold)
			var ring_pos := Vector3(0.0, -0.10, rz + 0.06)
			om.torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), ring_pos), 0.075, 0.022, 12, 6, gold)
			var bell_c := Vector3(0.0, -0.26, rz + 0.09)
			om.ellipsoid(X.translated(bell_c), Vector3(0.18, 0.18, 0.18), gold, 10, 16, 0.0, 0.0, 0.86, gold.lightened(0.15))
			# Equatorial bell seam ridge & dark acoustic slit.
			om.torus(X.translated(bell_c), 0.185, 0.018, 18, 6, gold.lightened(0.15))
			om.set_style(M.GLOSS_ENAMEL, P.NONE, 6.0, Color(0.12, 0.08, 0.05))
			om.rounded_box(X.translated(bell_c + Vector3(0.0, -0.09, 0.13)), Vector3(0.16, 0.032, 0.08), 0.01, Color(0.10, 0.07, 0.04))

		"pearls":
			# 20 graduated lustrous iridescent pearls strung on fine metallic wire with front V-dip!
			var n_p := 20
			var wire_pts := PackedVector3Array()
			for k in n_p:
				var ang := TAU * float(k) / n_p
				var front := maxf(0.0, sin(ang))
				var pos := Vector3(cos(ang) * rx, -0.16 * front * front, sin(ang) * rz)
				wire_pts.append(pos)
			om.set_style(M.METAL, P.NONE, 6.0, b, 0.1)
			om.tube_path(wire_pts, _const_radii(n_p, 0.018), 6, b, true)
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, Color.WHITE, 0.18)
			for k in n_p:
				var ang := TAU * float(k) / n_p
				var front := maxf(0.0, sin(ang))
				var pr := lerpf(0.095, 0.135, front)
				om.ellipsoid(X.translated(wire_pts[k]), Vector3(pr, pr, pr), a.lightened(0.12), 7, 12, 0.0, 0.0, 0.88)
			# Tiny jewel clasp at nape.
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.12)
			om.ellipsoid(X.translated(Vector3(0.0, 0.0, -rz)), Vector3(0.09, 0.07, 0.07), gold, 5, 8)

		"ruff":
			# Royal Elizabethan continuous sinusoidal accordion-pleated satin ruff with gold trim edge!
			om.set_style(M.SATIN_SILK, P.GOLD_TRIM, 7.0, b)
			var r_grid: Array = []
			var segs_r := 54
			for r_i in 5:
				var v := float(r_i) / 4.0
				var row := PackedVector3Array()
				for c_i in segs_r + 1:
					var ang := TAU * float(c_i % segs_r) / segs_r
					var wave := sin(ang * 18.0)
					var rad_x := rx * (0.94 + v * 0.56)
					var rad_z := rz * (0.94 + v * 0.56)
					var py := wave * (0.04 + 0.18 * v) - 0.06 * v
					row.append(Vector3(cos(ang) * rad_x, py, sin(ang) * rad_z))
				r_grid.append(row)
			om.wing_sheet(r_grid, a, b, true, 0.022, 0.78)

		"lei":
			# Lush braided tropical Hawaiian flower lei with 14 sculpted 3D blossoms & leaves!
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
				var pos := cord_pts[k]
				var out_d := Vector3(cos(ang), 0.15, sin(ang)).normalized()
				om.petal_flower(Transform3D(_basis_y(out_d), pos + out_d * 0.04), 0.22, 5, cols[k % cols.size()], Color(1.0, 0.88, 0.30), Color(0.30, 0.68, 0.30))

		"scarf":
			# Standalone RewardPop preview of chunky knit scarf.
			om.set_style(M.KNIT, P.PLAID, 5.0, b)
			om.torus(X.translated(Vector3(0.0, 0.08, 0.0)), 0.78, 0.18, 24, 10, a)
			om.torus(X.translated(Vector3(0.0, -0.06, 0.0)), 0.80, 0.17, 24, 10, a)
			var t_pts := PackedVector3Array([Vector3(0.28, -0.05, 0.78), Vector3(0.32, -0.45, 0.86), Vector3(0.34, -0.88, 0.82)])
			om.ribbon_path(t_pts, PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK]), PackedFloat32Array([0.34, 0.36, 0.38]), 0.09, a)
			om.set_style(M.KNIT, P.NONE, 8.0, b)
			for f_i in 5:
				var fx := 0.20 + float(f_i) * 0.07
				om.tube_path(PackedVector3Array([Vector3(fx, -0.88, 0.82), Vector3(fx, -1.04, 0.82)]), PackedFloat32Array([0.024, 0.018]), 5, b)

		"bandana":
			# Standalone RewardPop preview of patterned cotton bandana.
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

		_:
			om.set_style(M.CLOTH, P.NONE, 6.0, b)
			om.torus(X, rx, 0.10, 20, 8, a)


# ---------------------------------------------------------------------------
# SLOT 4: BACK & CLOTHES (10 shapes) — origin on shoulder-blade top, units = body_ry
# ---------------------------------------------------------------------------

static func _build_back(om: OutfitMesh, shape: String, a: Color, b: Color, p: Dictionary) -> void:
	var X := Transform3D.IDENTITY
	var brx: float = float(p.body_rx)
	var gold := Color(1.0, 0.84, 0.32)
	var straps := not bool(p.get("icon", false))

	match shape:
		"fairy_wings":
			# Curved jeweled back brooch + delicate shoulder ribbons + iridescent veined gossamer wings!
			_add_wing_harness(om, brx, a, b, gold, straps)
			for sx: float in [-1.0, 1.0]:
				# Upper sweeping gossamer wing blade.
				var up_grid: Array = []
				for r_i in 7:
					var v := float(r_i) / 6.0
					var row := PackedVector3Array()
					for c_i in 8:
						var u := float(c_i) / 7.0
						var span := u * 1.65
						var chord := sin(u * PI * 0.90 + 0.15) * (0.68 + 0.25 * u)
						var px := sx * (0.14 + span * 0.84)
						var py := 0.10 + span * 0.62 + (v - 0.45) * chord
						var pz := -0.10 - span * 0.56 - (1.0 - v) * 0.12 - sin(u * PI) * 0.12
						row.append(Vector3(px, py, pz))
					up_grid.append(row)
				om.set_style(T.FAIRY_WING, P.NONE, 5.0, b, 0.45, 0.0, true)
				om.wing_sheet(up_grid, a, b, false, 0.0, 0.95)
				# Delicate pearlescent filigree leading-edge vein.
				om.set_style(M.METAL, P.NONE, 6.0, b, 0.25)
				om.tube_path(up_grid[6] as PackedVector3Array, PackedFloat32Array([0.036, 0.032, 0.028, 0.025, 0.022, 0.018, 0.014, 0.012]), 6, b.lightened(0.2))
				# Lower delicate teardrop wing blade.
				var lo_grid: Array = []
				for r_i in 6:
					var v := float(r_i) / 5.0
					var row := PackedVector3Array()
					for c_i in 7:
						var u := float(c_i) / 6.0
						var span := u * 1.15
						var chord := sin(u * PI * 0.92 + 0.12) * 0.56
						var px := sx * (0.14 + span * 0.72)
						var py := -0.02 - span * 0.18 + (v - 0.5) * chord
						var pz := -0.18 - span * 0.68 - sin(u * PI) * 0.08
						row.append(Vector3(px, py, pz))
					lo_grid.append(row)
				om.set_style(T.FAIRY_WING, P.NONE, 5.0, a.lightened(0.25), 0.35, 0.0, true)
				om.wing_sheet(lo_grid, b, a.lightened(0.25), false, 0.0, 0.95)

		"butterfly_wings":
			# Velvet thorax clasp + scalloped monarch/swallowtail wings with velvety border & eyespots!
			_add_wing_harness(om, brx, a.darkened(0.45), b, gold, straps)
			var dark_edge := a.darkened(0.65)
			for sx: float in [-1.0, 1.0]:
				# Upper forewing.
				var fg: Array = []
				for r_i in 7:
					var v := float(r_i) / 6.0
					var row := PackedVector3Array()
					for c_i in 8:
						var u := float(c_i) / 7.0
						var span := u * 1.75
						var chord := sin(u * PI * 0.88 + 0.18) * (0.82 + 0.25 * u)
						var px := sx * (0.12 + span * 0.86)
						var py := 0.12 + span * 0.54 + (v - 0.42) * chord
						var pz := -0.08 - span * 0.48 - sin(u * PI) * 0.14
						row.append(Vector3(px, py, pz))
					fg.append(row)
				om.set_style(T.FAIRY_WING, P.NONE, 5.0, b, 0.30, 0.0, true)
				om.wing_sheet(fg, a, b, false, 0.0, 0.95)
				# Velvety outer wing margin + bright eyespot gem.
				om.set_style(M.VELVET_FELT, P.NONE, 7.0, dark_edge)
				om.tube_path(fg[6] as PackedVector3Array, _const_radii(8, 0.045), 6, dark_edge)
				om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.35)
				var spot_p: Vector3 = (fg[4] as PackedVector3Array)[5]
				om.ellipsoid(Transform3D(Basis.IDENTITY, spot_p + Vector3(0.0, 0.0, 0.02)), Vector3(0.14, 0.14, 0.04), b, 5, 10)
				# Lower hindwing.
				var hg: Array = []
				for r_i in 6:
					var v := float(r_i) / 5.0
					var row := PackedVector3Array()
					for c_i in 7:
						var u := float(c_i) / 6.0
						var span := u * 1.25
						var chord := sin(u * PI * 0.92 + 0.14) * 0.72
						var px := sx * (0.12 + span * 0.74)
						var py := -0.04 - span * 0.16 + (v - 0.5) * chord
						var pz := -0.20 - span * 0.64
						row.append(Vector3(px, py, pz))
					hg.append(row)
				om.set_style(T.FAIRY_WING, P.NONE, 5.0, a, 0.22, 0.0, true)
				om.wing_sheet(hg, b, a, false, 0.0, 0.95)
				om.set_style(M.VELVET_FELT, P.NONE, 7.0, dark_edge)
				om.tube_path(hg[0] as PackedVector3Array, _const_radii(7, 0.040), 6, dark_edge)

		"angel_wings":
			# Majestic 3-tier sculpted feathered angel wings with individual tapered curved feathers!
			_add_wing_harness(om, brx, a, b, gold, straps)
			om.set_style(M.FEATHER_HORN, P.NONE, 7.0, b.lightened(0.2), 0.06)
			for sx: float in [-1.0, 1.0]:
				# 3 overlapping tiers: primary (long), secondary (mid), covert (upper fluff).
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
						if up_f.length_squared() < 1e-6:
							up_f = Vector3.RIGHT
						up_f = up_f.normalized()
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

		"bat_wings":
			# Stitched leather harness + articulated wing-arms & 4 fanning bone spars + scalloped membranes!
			_add_wing_harness(om, brx, a, b, a.lightened(0.15), straps)
			for sx: float in [-1.0, 1.0]:
				var sh := Vector3(sx * 0.16, 0.08, -0.08)
				var elbow := Vector3(sx * 0.72, 0.42, -0.18)
				var wrist := Vector3(sx * 1.18, 0.76, -0.24)
				var tips := [
					Vector3(sx * 1.82, 0.78, -0.44),
					Vector3(sx * 1.62, 0.22, -0.48),
					Vector3(sx * 1.16, -0.12, -0.44),
					Vector3(sx * 0.56, -0.16, -0.34),
				]
				# Leading wing-arm spar + tiny ivory thumb claw!
				om.set_style(M.LEATHER, P.NONE, 7.0, a.darkened(0.15))
				om.tube_path(PackedVector3Array([sh, elbow, wrist]), PackedFloat32Array([0.072, 0.056, 0.048]), 8, a.darkened(0.18))
				om.set_style(M.FEATHER_HORN, P.NONE, 6.0, Color(0.95, 0.92, 0.82))
				om.tube_path(PackedVector3Array([wrist, wrist + Vector3(sx * 0.06, 0.18, 0.10)]), PackedFloat32Array([0.036, 0.008]), 6, Color(0.95, 0.92, 0.82))
				# 4 finger spars + scalloped curved leathery membranes between each pair!
				for f_i in tips.size():
					var t_pt: Vector3 = tips[f_i]
					var mid_pt := wrist.lerp(t_pt, 0.5) + Vector3(0.0, 0.06, 0.05)
					om.set_style(M.LEATHER, P.NONE, 7.0, a.darkened(0.22))
					om.tube_path(PackedVector3Array([wrist, mid_pt, t_pt]), PackedFloat32Array([0.038, 0.028, 0.016]), 6, a.darkened(0.22))
					if f_i < tips.size() - 1:
						var next_t: Vector3 = tips[f_i + 1]
						var m_grid: Array = []
						for r_i in 5:
							var v := float(r_i) / 4.0
							var row := PackedVector3Array()
							for c_i in 6:
								var u := float(c_i) / 5.0
								var edge_a := wrist.lerp(t_pt, v)
								var edge_b := wrist.lerp(next_t, v)
								var pt := edge_a.lerp(edge_b, u)
								# Scalloped inward arch at trailing edge (v -> 1).
								var scallop := sin(u * PI) * 0.22 * v * v
								pt = pt.lerp(wrist, scallop) + Vector3(0.0, 0.04 * sin(u * PI) * sin(v * PI), 0.04 * sin(v * PI))
								row.append(pt)
							m_grid.append(row)
						om.set_style(M.LEATHER, P.NONE, 6.0, b)
						om.wing_sheet(m_grid, a, b, true, 0.020, 0.82, a.darkened(0.18))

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
				om.rounded_box(tilt * Transform3D(Basis(Vector3.BACK, sx * 0.22), Vector3(sx * 0.58, 0.06, -0.90)), Vector3(0.16, 0.30, 0.56), 0.075, b.darkened(0.06))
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

		"cape":
			# Standalone RewardPop preview of royal velvet cape.
			om.set_style(M.VELVET_FELT, P.GOLD_TRIM, 6.0, gold)
			var c_grid: Array = []
			for r_i in 8:
				var v := float(r_i) / 7.0
				var row := PackedVector3Array()
				var hw := lerpf(0.45, 0.95, v)
				for c_i in 11:
					var u := lerpf(-1.0, 1.0, float(c_i) / 10.0)
					var pleat := sin(u * PI * 3.0) * 0.06 * v
					row.append(Vector3(u * hw, 0.25 - v * 0.85 + pleat, 0.45 - v * 1.35 - 0.18 * u * u))
				c_grid.append(row)
			om.wing_sheet(c_grid, a, gold, true, 0.036, 0.88, b)
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.12)
			om.gem(X.translated(Vector3(0.0, 0.26, 0.48)), 0.14, 0.08, 6, b)

		"tutu":
			# Standalone RewardPop preview of ruffled multi-tier translucent tulle tutu.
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
						var ruff := sin(ang * 14.0 + float(tier) * 1.5) * 0.10 * v
						row.append(Vector3(cos(ang) * rr, -0.05 + float(tier) * 0.09 - v * 0.18 + ruff, sin(ang) * rr))
					g.append(row)
				om.wing_sheet(g, t_col, b, false, 0.0, 0.92)

		"shell":
			# Standalone RewardPop preview of sculpted hexagonal turtle shell.
			om.set_style(M.FEATHER_HORN, P.HEX_SCUTE, 5.0, b)
			om.lathe(X, [Vector2(0.95, -0.15), Vector2(0.98, 0.02), Vector2(0.84, 0.36), Vector2(0.48, 0.56), Vector2(0.0, 0.62)], 20, a, {"ellip": Vector2(0.95, 1.25), "cap_bottom": true})
			om.set_style(M.FEATHER_HORN, P.NONE, 6.0, b)
			om.torus(X.translated(Vector3(0.0, -0.10, 0.0)), 0.98, 0.10, 22, 8, b, 0.0, TAU, Vector3(0.96, 1.0, 1.26))

		"sweater":
			# Standalone RewardPop preview of cozy cable-knit sweater.
			om.set_style(M.KNIT, P.STRIPES, 6.0, b)
			om.lathe(X, [Vector2(0.68, -0.65), Vector2(0.74, 0.0), Vector2(0.66, 0.55), Vector2(0.48, 0.72)], 22, a, {"ellip": Vector2(1.0, 0.85), "cap_bottom": true, "cap_top": true})
			om.set_style(M.KNIT, P.NONE, 8.0, b)
			om.torus(X.translated(Vector3(0.0, 0.70, 0.0)), 0.48, 0.11, 20, 8, b, 0.0, TAU, Vector3(1.0, 1.1, 0.85))
			om.torus(X.translated(Vector3(0.0, -0.62, 0.0)), 0.68, 0.09, 20, 8, b, 0.0, TAU, Vector3(1.0, 1.0, 0.85))

		_:
			om.set_style(M.CLOTH, P.NONE, 6.0, b)
			om.ellipsoid(X, Vector3(0.5, 0.5, 0.5), a)


static func _add_wing_harness(om: OutfitMesh, brx: float, a: Color, b: Color, gold: Color, straps := true) -> void:
	# Cute curved jeweled clasp resting on shoulder blades + delicate shoulder straps hugging chest sides.
	om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
	om.rounded_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.04, -0.08)), Vector3(0.46, 0.14, 0.36), 0.05, a)
	om.set_style(M.METAL, P.NONE, 6.0, gold, 0.12)
	om.gem(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.13, -0.08)), 0.11, 0.06, 6, b)
	# Soft ribbon loops curving down around shoulder flanks.
	if not straps:
		return
	om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
	for sx: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		var nrms := PackedVector3Array()
		for i in 9:
			var ang := lerpf(0.0, PI * 0.72, float(i) / 8.0)
			var px := sx * (sin(ang) * (brx + 0.06) + (1.0 - sin(ang)) * 0.22)
			var py := -1.0 + cos(ang) * 1.04
			var pz := -0.08 + sin(ang) * 0.22
			pts.append(Vector3(px, py, pz))
			nrms.append(Vector3(sx * sin(ang), cos(ang), 0.15).normalized())
		om.ribbon_path(pts, nrms, _const_radii(9, 0.12), 0.025, b)


static func _add_chest_straps(om: OutfitMesh, brx: float, strap_col: Color, gold: Color) -> void:
	om.set_style(M.LEATHER, P.STITCHING, 7.0, strap_col.lightened(0.3))
	for sx: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		var nrms := PackedVector3Array()
		for i in 11:
			var ang := lerpf(0.0, PI * 0.88, float(i) / 10.0)
			var px := sx * (sin(ang) * (brx + 0.07) + (1.0 - sin(ang)) * 0.32)
			var py := -0.96 + cos(ang) * 1.04
			var pz := -0.12 + sin(ang) * 0.42
			pts.append(Vector3(px, py, pz))
			nrms.append(Vector3(sx * sin(ang), cos(ang), 0.25).normalized())
		om.ribbon_path(pts, nrms, _const_radii(11, 0.15), 0.032, strap_col)
	# Metallic chest buckle at front.
	om.set_style(M.METAL, P.NONE, 6.0, gold, 0.08)
	om.rounded_box(Transform3D(Basis.IDENTITY, Vector3(0.0, -1.05, 0.36)), Vector3(0.24, 0.18, 0.08), 0.02, gold)


# ---------------------------------------------------------------------------
# SKINNED GARMENTS (in Kitten model rest-pose space!)
# ---------------------------------------------------------------------------

static func _torso_weights(info: Dictionary, z_pos: float) -> Array:
	var L: float = maxf(float(info.get("body_length", 0.25)), 0.05)
	var u := clampf((z_pos + L * 0.5) / L, 0.0, 1.0)
	if u > 0.92:
		var k := clampf((u - 0.92) / 0.16, 0.0, 0.55)
		return [B.CHEST, 1.0 - k, B.NECK, k]
	return KittenBuilder._chain_w(u, [0.2, 0.5, 0.8], [B.HIPS, B.SPINE, B.CHEST])


static func _build_skinned_garment(item: Dictionary, kitten: Kitten, fit: Dictionary) -> ArrayMesh:
	var om := OutfitMesh.new()
	var info: Dictionary = fit.info
	var a: Color = item.colors[0]
	var b: Color = item.colors[1]
	var shape: String = str(item.get("shape", ""))
	var fur_b: float = fit.fur_body
	var fur_ch: float = fit.fur_chest
	var fur_n: float = fit.fur_neck
	var L: float = fit.body_length
	var gold := Color(1.0, 0.84, 0.32)

	var torso_skin := func(pos: Vector3) -> Array:
		return _torso_weights(info, pos.z)

	match shape:
		"sweater":
			# Form-fitting chunky cable-knit cat sweater hugging the exact torso contour + fur clearance!
			om.set_skin_func(torso_skin)
			var u_steps := 16
			var ang_segs := 28
			var s_grid: Array = []
			for r_i in u_steps + 1:
				var t := float(r_i) / u_steps
				var u := lerpf(0.14, 0.93, t)
				var sec := KittenBuilder.body_section(info, u)
				var c: Vector3 = sec.center
				var rx_s: float = float(sec.rx) + fur_b + 0.005
				var ry_s: float = float(sec.ry) + fur_b + 0.005
				var row := PackedVector3Array()
				for c_i in ang_segs + 1:
					var ang := TAU * float(c_i % ang_segs) / ang_segs
					# ang = 0 is top (+Y), PI/2 is left (+X), PI is belly (-Y), 3PI/2 is right (-X)
					var sx_v := sin(ang)
					var cy_v := cos(ang)
					# High-cut belly hem near rear so hind legs & belly stay cleanly free;
					# gentle sleeve relief around front shoulders (u ~ 0.72..0.88, lower sides).
					var z_shift := 0.0
					if t < 0.25 and cy_v < 0.0:
						z_shift = (-cy_v) * (1.0 - t / 0.25) * L * 0.16
					var px := sx_v * rx_s
					var py := c.y + cy_v * ry_s
					var pz := c.z + z_shift
					row.append(Vector3(px, py, pz))
				s_grid.append(row)
			om.set_style(M.KNIT, P.STRIPES, 7.0, b)
			om.wing_sheet(s_grid, a, a.darkened(0.05), true, 0.006, 0.88)

			# Rolled ribbed turtleneck collar at front (u = 0.93) & ribbed bottom hem cuff (u = 0.14)!
			om.set_style(M.KNIT, P.NONE, 10.0, b)
			for end_idx in [0, u_steps]:
				var ring_pts := PackedVector3Array()
				var ring_row: PackedVector3Array = s_grid[end_idx]
				for k in ang_segs:
					ring_pts.append(ring_row[k])
				var cuff_r := 0.011 if end_idx == u_steps else 0.0085
				om.tube_path(ring_pts, _const_radii(ang_segs, cuff_r), 8, b, true)

		"cape":
			# Regal draped velvet storybook cape with curved collar strap, gleaming front gem clasp,
			# gold hem trim, satin lining & 5 natural sinusoidal hem pleats!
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
					var px := sin(ang) * (rx_s + pleat)
					var py := c.y + cos(ang) * (ry_s + pleat) + 0.004 * (1.0 - v) - 0.014 * maxf(0.0, -u)
					row.append(Vector3(px, py, z_val))
				c_grid.append(row)
			om.set_style(M.VELVET_FELT, P.GOLD_TRIM, 6.0, gold)
			om.wing_sheet(c_grid, a, gold, true, 0.0055, 0.88, b)

			# Curved velvet collar strap around neck base + gleaming gold & gem front clasp!
			var neck_skin := func(_pos: Vector3) -> Array:
				return [B.NECK, 0.65, B.CHEST, 0.35]
			om.set_skin_func(neck_skin)
			var nb: Vector3 = fit.neck_base
			var nt: Vector3 = fit.neck_top
			var nc := nb.lerp(nt, 0.30)
			var n_basis: Basis = fit.neck_basis
			var col_rx: float = fit.neck_r_mid + fur_n * 0.86 + 0.005
			var col_rz: float = fit.neck_r_mid * 1.08 + fur_n * 0.94 + 0.006
			om.set_style(M.METAL, P.NONE, 6.0, gold, 0.10)
			om.torus(Transform3D(n_basis, nc), 1.0, 0.0055, 22, 7, gold, 0.0, TAU, Vector3(col_rx, 1.0, col_rz))
			var clasp_pos := nc + n_basis * Vector3(0.0, 0.0, col_rz + 0.004)
			om.set_style(M.GEM_PEARL, P.NONE, 6.0, b, 0.25)
			om.gem(Transform3D(_basis_y(n_basis.z), clasp_pos), 0.014, 0.009, 6, b)

		"tutu":
			# Enchanting ballerina multi-tier translucent tulle tutu + satin waistband & cute back bow!
			om.set_skin_func(torso_skin)
			var u_waist := 0.36
			var sec := KittenBuilder.body_section(info, u_waist)
			var wc: Vector3 = sec.center
			var wrx: float = float(sec.rx) + fur_b + 0.005
			var wry: float = float(sec.ry) + fur_b + 0.005
			# Satin waistband hugging waist cleanly.
			om.set_style(M.SATIN_SILK, P.NONE, 6.0, b)
			var wb_pts := PackedVector3Array()
			var segs_w := 28
			for k in segs_w:
				var ang := TAU * float(k) / segs_w
				wb_pts.append(Vector3(sin(ang) * wrx, wc.y + cos(ang) * wry, wc.z))
			om.tube_path(wb_pts, _const_radii(segs_w, 0.0095), 8, b, true)
			# Cute sculpted satin ribbon bow on lower back!
			var bow_p := Vector3(0.0, wc.y + wry + 0.010, wc.z)
			for sx: float in [-1.0, 1.0]:
				om.ellipsoid(Transform3D(Basis(Vector3.UP, sx * 0.25), bow_p + Vector3(sx * 0.022, 0.004, -0.004)), Vector3(0.024, 0.010, 0.016), b, 5, 10)
			om.ellipsoid(Transform3D(Basis.IDENTITY, bow_p + Vector3(0.0, 0.005, 0.0)), Vector3(0.010, 0.010, 0.010), a, 4, 8)
			# 3 flared, ruffled, undulating translucent tulle skirt tiers clearing hind legs & tail!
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
						var rad_x := wrx + v * (flare + wave)
						var rad_y := wry + v * (flare * 0.85 + wave)
						var pz := z_off - v * (0.042 + float(tier) * 0.008) + wave * 0.6
						row.append(Vector3(sin(ang) * rad_x, wc.y + cos(ang) * rad_y, pz))
					g.append(row)
				om.wing_sheet(g, tier_cols[tier], b, false, 0.0, 0.92)

		"shell":
			# Torso-conforming domed hexagonal turtle carapace + marginal flange + stitched belly straps!
			om.set_skin_func(torso_skin)
			var u_steps := 12
			var a_segs := 18
			var sh_grid: Array = []
			for r_i in u_steps + 1:
				var v := float(r_i) / u_steps
				var u := lerpf(0.10, 0.86, v)
				var sec := KittenBuilder.body_section(info, u)
				var c: Vector3 = sec.center
				var dome_l := sin(v * PI)
				var rx_s: float = float(sec.rx) + fur_b + 0.006 + dome_l * 0.012
				var ry_s: float = float(sec.ry) + fur_b + 0.006 + dome_l * 0.028
				var row := PackedVector3Array()
				for c_i in a_segs + 1:
					var su := lerpf(-1.0, 1.0, float(c_i) / a_segs)
					var ang := su * PI * 0.56
					var px := sin(ang) * rx_s
					var py := c.y + cos(ang) * ry_s
					row.append(Vector3(px, py, c.z))
				sh_grid.append(row)
			om.set_style(M.FEATHER_HORN, P.HEX_SCUTE, 5.0, b)
			om.wing_sheet(sh_grid, a, b, true, 0.009, 0.86, b.darkened(0.25))
			# Raised dorsal hexagonal scute plates along the spine.
			om.set_style(M.FEATHER_HORN, P.NONE, 6.0, b)
			for k in 4:
				var u := lerpf(0.24, 0.72, float(k) / 3.0)
				var sec := KittenBuilder.body_section(info, u)
				var c: Vector3 = sec.center
				var dome_l := sin(((u - 0.10) / 0.76) * PI)
				var top_y: float = c.y + float(sec.ry) + fur_b + 0.010 + dome_l * 0.028
				om.ellipsoid(Transform3D(Basis.IDENTITY, Vector3(0.0, top_y, c.z)), Vector3(0.028, 0.009, 0.026), b if k % 2 == 0 else a.lightened(0.18), 5, 6)
			# Thick marginal rim flange around the shell perimeter + stitched leather belly straps!
			om.set_style(M.FEATHER_HORN, P.NONE, 6.0, b)
			var rim_pts := PackedVector3Array()
			for r_i in u_steps + 1:
				rim_pts.append((sh_grid[r_i] as PackedVector3Array)[a_segs])
			for r_i in range(u_steps, -1, -1):
				rim_pts.append((sh_grid[r_i] as PackedVector3Array)[0])
			om.tube_path(rim_pts, _const_radii(rim_pts.size(), 0.0095), 7, b, true)
			# Leather belly/chest harness straps holding shell snugly.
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
			# Chunky cable-knit double-wrap neck coil + tucked front knot + 2 draped chest tails with tassels!
			var nm: Vector3 = fit.neck_mid
			var nb_basis: Basis = fit.neck_basis
			var col_rx: float = fit.neck_r_mid + fur_n * 0.88 + 0.005
			var col_rz: float = fit.neck_r_mid * 1.08 + fur_n * 0.96 + 0.006
			var neck_only := func(_pos: Vector3) -> Array:
				return [B.NECK, 0.85, B.CHEST, 0.15]
			om.set_skin_func(neck_only)
			om.set_style(M.KNIT, P.PLAID, 5.5, b)
			om.torus(Transform3D(nb_basis, nm + nb_basis.y * 0.008), 1.0, 0.016, 26, 10, a, 0.0, TAU, Vector3(col_rx, 1.0, col_rz))
			om.torus(Transform3D(nb_basis, nm - nb_basis.y * 0.011), 1.0, 0.015, 26, 10, a, 0.0, TAU, Vector3(col_rx * 1.03, 1.0, col_rz * 1.03))
			# Chunky front knot resting cleanly ahead of throat fur.
			var knot_p := nm + nb_basis * Vector3(0.016, -0.008, col_rz + 0.010)
			om.ellipsoid(Transform3D(nb_basis, knot_p), Vector3(0.022, 0.018, 0.018), b, 6, 10)
			# Draped front scarf tails blending smoothly from NECK -> CHEST!
			var sec_front := KittenBuilder.body_section(info, 0.96)
			var chest_z: float = (sec_front.center as Vector3).z + float(sec_front.ry) * 0.85 + fur_ch + 0.008
			var scarf_tail_skin := func(pos: Vector3) -> Array:
				var k := clampf((nm.y - pos.y) / 0.075, 0.0, 1.0)
				return [B.NECK, 1.0 - k, B.CHEST, k]
			om.set_skin_func(scarf_tail_skin)
			for tail_i in 2:
				var sx := 0.022 if tail_i == 0 else -0.008
				var t_len := 0.078 if tail_i == 0 else 0.056
				var t_z_off := 0.007 if tail_i == 0 else 0.0
				var t_pts := PackedVector3Array()
				var t_nrm := PackedVector3Array()
				for k in 6:
					var f := float(k) / 5.0
					var py := knot_p.y - f * t_len
					var pz := maxf(knot_p.z + f * 0.006, chest_z + 0.005) + t_z_off
					t_pts.append(Vector3(sx + f * (0.008 if tail_i == 0 else -0.006), py, pz))
					t_nrm.append(Vector3(0.0, 0.15, 1.0).normalized())
				om.set_style(M.KNIT, P.STRIPES, 6.0, b)
				om.ribbon_path(t_pts, t_nrm, PackedFloat32Array([0.028, 0.030, 0.032, 0.033, 0.034, 0.035]), 0.0085, a)
				# Woven fringe tassels at the bottom of each tail!
				om.set_style(M.KNIT, P.NONE, 8.0, b)
				var end_p: Vector3 = t_pts[5]
				for fr in 5:
					var fx := lerpf(-0.014, 0.014, float(fr) / 4.0)
					om.tube_path(PackedVector3Array([end_p + Vector3(fx, 0.0, 0.0), end_p + Vector3(fx * 1.1, -0.015, 0.002)]), PackedFloat32Array([0.0024, 0.0018]), 5, b)

		"bandana":
			# Rolled patterned cotton collar wrap + back knot + curved draped triangular chest bib!
			var nm: Vector3 = fit.neck_mid
			var nb_basis: Basis = fit.neck_basis
			var col_rx: float = fit.neck_r_mid + fur_n * 0.88 + 0.005
			var col_rz: float = fit.neck_r_mid * 1.08 + fur_n * 0.96 + 0.006
			var neck_only := func(_pos: Vector3) -> Array:
				return [B.NECK, 0.85, B.CHEST, 0.15]
			om.set_skin_func(neck_only)
			om.set_style(M.CLOTH, P.POLKA_DOTS, 7.0, b)
			om.torus(Transform3D(nb_basis, nm), 1.0, 0.010, 26, 8, a, 0.0, TAU, Vector3(col_rx, 1.0, col_rz))
			# Cute little knot at back of neck.
			var back_p := nm + nb_basis * Vector3(0.0, 0.0, -col_rz - 0.004)
			om.ellipsoid(Transform3D(nb_basis, back_p), Vector3(0.013, 0.010, 0.010), a.darkened(0.08), 5, 8)
			# Curved triangular front bandana bib draping smoothly down the chest!
			var sec_front := KittenBuilder.body_section(info, 0.96)
			var chest_z: float = (sec_front.center as Vector3).z + float(sec_front.ry) * 0.90 + fur_ch + 0.018
			var bib_skin := func(pos: Vector3) -> Array:
				var k := clampf((nm.y - pos.y) / 0.070, 0.0, 1.0)
				return [B.NECK, 1.0 - k, B.CHEST, k]
			om.set_skin_func(bib_skin)
			var b_grid: Array = []
			for r_i in 7:
				var v := float(r_i) / 6.0
				var row := PackedVector3Array()
				var ang_span := lerpf(0.95, 0.06, v)
				for c_i in 9:
					var u := lerpf(-1.0, 1.0, float(c_i) / 8.0)
					var ang := u * ang_span
					var fold := sin(u * PI * 2.0) * 0.003 * v
					var px := sin(ang) * (col_rx * 1.04)
					var base_p := nm + nb_basis * Vector3(px, -v * 0.068, cos(ang) * (col_rz * 1.04))
					base_p.z = maxf(base_p.z, chest_z * v + base_p.z * (1.0 - v)) + fold
					row.append(base_p)
				b_grid.append(row)
			om.set_style(M.CLOTH, P.POLKA_DOTS, 7.0, b)
			om.wing_sheet(b_grid, a, b, true, 0.004, 0.88)

	return om.commit(null, true)

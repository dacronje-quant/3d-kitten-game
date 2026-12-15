class_name OutfitBuilder
extends RefCounted
## Builds high-craft procedural outfit meshes and dresses a Kitten in them.
## Uses OutfitMesh (procedural PBR weaves, knits, velvet, leather, metals,
## faceted gems, optical glass lenses, iridescent gossamer wings, sheer tulle)
## and exact per-breed anatomical measurements + live fur-shell clearances.
##
## Soft torso garments (cape, pumpkin_cape, tutu, shell, sweater, hoodie,
## sundress, scarf, bandana) and all 4-paw footwear (Slot.PAWS) are skinned
## directly to the Kitten's 28-bone skeleton so they deform cleanly with every
## animation and breed.
##
##   OutfitBuilder.dress(kitten, {"hat": "crown_golden", "paws": "sneakers_cherry"})
##   OutfitBuilder.make_mesh(item)  (stand-alone preview, e.g. RewardPop)

const META := "_outfit"
const MAX_CACHE := 400
const M := OutfitMesh.Mat
const P := OutfitMesh.Pat

const SKINNED_SHAPES := [
	"cape", "pumpkin_cape", "tutu", "shell", "sweater", "hoodie", "sundress",
	"scarf", "bandana",
]

## Hats that go over a Kittycorn's horn. Out of the others it sticks, or they go round it.
const OVER_HORN := [
	"party_hat", "top_hat", "chef_hat", "cowboy_hat", "pirate_hat", "wizard_hat", "witch_hat", "santa_hat",
	"pumpkin_hat", "ghost_hood", "unicorn_horn", "sushi_hat", "ducky_hat",
]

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
	kitten.horn_tucked = str(OutfitCatalog.get_item(str(equipped.get("hat", ""))).get("shape", "")) in OVER_HORN
	for slot in equipped:
		var item := OutfitCatalog.get_item(str(equipped[slot]))
		if item.is_empty() or int(item.slot) == OutfitCatalog.Slot.COAT:
			continue
		var shape: String = str(item.get("shape", ""))
		var use_skinned: bool = (shape in SKINNED_SHAPES or int(item.slot) == OutfitCatalog.Slot.PAWS)
		if use_skinned and kitten.mesh_instance and kitten.mesh_instance.skin:
			var sm := OutfitShapesBody.build_skinned_garment(item, kitten, fit)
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
			if item.shape == "crown":
				at.y -= rh * 0.032
			params = _hat_params(fit)
		OutfitCatalog.Slot.FACE:
			bone = "head"
			var el: Vector3 = fit.eye_l
			var er: Vector3 = fit.eye_r
			at = Vector3(0.0, (el.y + er.y) * 0.5, fit.eye_front_z + 0.055 * rh)
			s = rh
			params = _face_params(fit, at)
		OutfitCatalog.Slot.MOUTH:
			bone = "head"
			at = fit.mouth_pos + Vector3(0.0, 0.0, fit.fur_m * 0.18)
			s = rh
			if item.shape == "rose":
				at.z -= rh * 0.085
			elif item.shape == "pumpkin_bucket":
				at.z -= rh * 0.31
			params = {}
		OutfitCatalog.Slot.NECK:
			bone = "neck"
			at = fit.neck_mid
			basis = fit.neck_basis
			s = rh
			params = _neck_params(fit)
		OutfitCatalog.Slot.BACK:
			bone = "chest"
			var sec: Dictionary = fit.shoulder_sec
			# Leave room for the head to turn over taller packs, especially on
			# round-faced cats. The straps still follow the local rib cage.
			if item.shape in ["guitar", "rainbow_cloud", "easter_basket", "shark_fin"]:
				sec = KittenBuilder.body_section(fit.info, 0.56)
			elif str(item.shape).ends_with("_wings"):
				sec = KittenBuilder.body_section(fit.info, 0.64)
			at = Vector3(0.0, (sec.center as Vector3).y + float(sec.ry) + fit.fur_body, (sec.center as Vector3).z)
			s = fit.body_ry
			params = _back_params(fit, sec)
		_:
			return
	var idx := kitten.skeleton.find_bone(bone)
	if idx < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	att.set_meta(META, true)
	kitten.skeleton.add_child(att)
	var mi := MeshInstance3D.new()
	var wings := str(item.get("shape", "")).ends_with("_wings")
	if wings:
		params.part = "harness"
	mi.mesh = make_mesh(item, params)
	var bone_rest := kitten.skeleton.get_bone_global_rest(idx).origin
	mi.transform = Transform3D(basis.scaled(Vector3.ONE * s), at - bone_rest)
	if wings:
		var both: Array[ArrayMesh] = []
		for side: String in ["left", "right"]:
			params.part = side
			both.append(make_mesh(item, params))
		var pair := WingPair.new()
		mi.add_child(pair)
		pair.setup(kitten, both, Vector3(0.14, 0.08, -0.1))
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
			OutfitShapesHead.build_hat(om, shape, a, b, norm, item)
		OutfitCatalog.Slot.FACE:
			OutfitShapesHead.build_face(om, shape, a, b, norm)
		OutfitCatalog.Slot.MOUTH:
			OutfitShapesHead.build_mouth(om, shape, a, b, norm)
		OutfitCatalog.Slot.NECK:
			OutfitShapesBody.build_neck(om, shape, a, b, norm)
		OutfitCatalog.Slot.BACK:
			OutfitShapesBody.build_back(om, shape, a, b, norm)
		OutfitCatalog.Slot.PAWS:
			OutfitShapesBody.build_paws_preview(om, shape, a, b)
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
static func garment_mesh(item: Dictionary, kitten: Kitten, icon := false) -> ArrayMesh:
	if kitten == null or kitten.info.is_empty():
		return make_mesh(item)
	return OutfitShapesBody.build_skinned_garment(item, kitten, _measure_kitten(kitten), icon)


# ---------------------------------------------------------------------------
# Anatomical & Fur-Shell Measurement
# ---------------------------------------------------------------------------

static func _measure_kitten(kitten: Kitten) -> Dictionary:
	var info := kitten.info
	var br := kitten.get_breed()
	var fur_m := br.fur_metres() if kitten.fur_quality > 0 else 0.0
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
	# Allow the front of a collar to sit higher than the slope of the spine.
	var collar_up := neck_axis.lerp(Vector3.UP, 0.25).normalized()
	var neck_fwd := Vector3.RIGHT.cross(collar_up).normalized()
	var neck_basis := Basis(Vector3.RIGHT, collar_up, neck_fwd)
	var neck_mid := neck_base.lerp(neck_top, 0.56)
	var body_ry: float = float(info.get("body_ry", 0.07))
	var body_rx: float = float(info.get("body_rx", 0.065))
	var body_len: float = float(info.get("body_length", 0.25))

	var fur_crown := fur_m * 0.48 * 0.86
	var fur_brow := fur_m * 0.42 * 0.84
	var fur_temple := fur_m * (0.67 + 0.32 * ruff) * 0.86
	var fur_cheek := fur_m * (0.80 + 0.90 * ruff) * 0.82
	var fur_neck := fur_m * (1.0 + 1.38 * ruff) * (1.0 - 0.14 * soft) * 0.88
	var fur_body := fur_m * 0.72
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
		"mouth_pos": info.get("mouth_pos", hc + Vector3(0.0, -rh * 0.36, rh * 0.95)),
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
		"head_ry": (fit.head_ry + fit.fur_crown) / rh,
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
	var rx_c: float = (fit.neck_r_mid + fit.fur_neck * 0.64 + 0.004) / rh
	var rz_c: float = (maxf(fit.neck_r_mid * 1.14, fit.body_rx * 0.96) + fit.fur_neck * 0.64 + 0.009) / rh
	return {
		"neck_rx": rx_c,
		"neck_rz": rz_c,
	}


static func _back_params(fit: Dictionary, sec: Dictionary) -> Dictionary:
	var bry: float = maxf(fit.body_ry, 0.02)
	return {
		"body_rx": (float(sec.rx) + fit.fur_body) / bry,
		"body_len": fit.body_length / bry,
		"fur_b": fit.fur_body / bry,
	}


static func _q(v: float, step := 0.01) -> float:
	return snappedf(v, step)


static func _normalize_params(slot: int, p: Dictionary) -> Dictionary:
	match slot:
		OutfitCatalog.Slot.HAT:
			return {
				"head_rx": _q(float(p.get("head_rx", 1.15))),
				"head_ry": _q(float(p.get("head_ry", 0.96))),
				"head_rz": _q(float(p.get("head_rz", 1.00))),
				"ear_x": _q(float(p.get("ear_x", 0.50))),
				"ear_y": _q(float(p.get("ear_y", -0.32))),
				"ear_z": _q(float(p.get("ear_z", 0.06))),
				"ear_w": _q(float(p.get("ear_w", 0.72))),
				"ear_gap": _q(float(p.get("ear_gap", 0.36))),
				"ear_top": _q(float(p.get("ear_top", 0.45))),
				"ear_fold": _q(float(p.get("ear_fold", 0.0)), 0.2),
				"fur_c": _q(float(p.get("fur_c", 0.08))),
				"icon": bool(p.get("icon", false)),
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
				"icon": bool(p.get("icon", false)),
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
				"part": str(p.get("part", "")),
			}
	return {}

class_name OutfitBuilder
extends RefCounted
## Builds outfit meshes and dresses a Kitten in them. Every item is made from
## MeshKit shapes in "head units" (the head's radius = 1), then attached to the
## right bone (head, neck, chest) so it follows every animation and breed.
##
##   OutfitBuilder.dress(kitten, {"hat": "crown_golden", "face": "eye_patch_coal"})
##   OutfitBuilder.make_mesh(item)  (a stand-alone preview, e.g. popping out of a chest)

const META := "_outfit"
const MAX_CACHE := 400

static var _cache: Dictionary = {}


## Removes old outfit pieces and attaches the equipped ones (slot name -> item id).
static func dress(kitten: Kitten, equipped: Dictionary) -> void:
	if kitten == null or kitten.skeleton == null or kitten.info.is_empty():
		return
	for c in kitten.skeleton.get_children():
		if c.has_meta(META):
			kitten.skeleton.remove_child(c)
			c.queue_free()
	var info := kitten.info
	var rh: float = info.get("head_radius", 0.08)
	var hc: Vector3 = info.get("head_center", Vector3(0, 0.3, 0.1))
	for slot in equipped:
		var item := OutfitCatalog.get_item(str(equipped[slot]))
		if item.is_empty() or item.slot == OutfitCatalog.Slot.COAT:
			continue
		var bone := "head"
		var at := hc + Vector3(0, rh * 0.86, 0)
		var s := rh
		match int(item.slot):
			OutfitCatalog.Slot.FACE:
				var el := _bone_pos(kitten, "eye_l")
				var er := _bone_pos(kitten, "eye_r")
				at = (el + er) * 0.5 + Vector3(0, 0, float(info.get("eye_radius", rh * 0.3)) * 0.9)
			OutfitCatalog.Slot.NECK:
				bone = "neck"
				at = _bone_pos(kitten, "neck").lerp(hc, 0.25) + Vector3(0, -rh * 0.35, 0)
			OutfitCatalog.Slot.BACK:
				bone = "chest"
				var ch := _bone_pos(kitten, "chest")
				at = Vector3(0, float(info.get("body_y", ch.y)) + float(info.get("body_ry", rh)) * 0.92, ch.z - rh * 0.3)
				s = float(info.get("body_ry", rh))
		var idx := kitten.skeleton.find_bone(bone)
		if idx < 0:
			continue
		var att := BoneAttachment3D.new()
		att.bone_name = bone
		att.set_meta(META, true)
		kitten.skeleton.add_child(att)
		var params := {}
		if int(item.slot) == OutfitCatalog.Slot.FACE:
			var el := _bone_pos(kitten, "eye_l")
			params = {
				"eye_dx": snappedf(absf(el.x) / rh, 0.05),
				"eye_r": snappedf(float(info.get("eye_radius", rh * 0.3)) / rh, 0.05),
			}
		var mi := MeshInstance3D.new()
		mi.mesh = make_mesh(item, params)
		var bone_rest := kitten.skeleton.get_bone_global_rest(idx).origin
		mi.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), at - bone_rest)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		att.add_child(mi)


static func _bone_pos(kitten: Kitten, bone: String) -> Vector3:
	var i := kitten.skeleton.find_bone(bone)
	return kitten.skeleton.get_bone_global_rest(i).origin if i >= 0 else Vector3.ZERO


## A closed loop of thin bars (glasses rims).
static func _rim(mk: MeshKit, pts: PackedVector3Array, thick: float, col: Color) -> void:
	for i in pts.size():
		var p0 := pts[i]
		var p1 := pts[(i + 1) % pts.size()]
		var d := p1 - p0
		if d.length() < 0.0001:
			continue
		var x := d.normalized()
		var z := Vector3.BACK
		var y := z.cross(x).normalized()
		mk.box(Transform3D(Basis(x, y, z), (p0 + p1) * 0.5), Vector3(d.length() + thick * 0.6, thick, thick), col)


static func make_mesh(item: Dictionary, params := {}) -> ArrayMesh:
	var norm_params := params
	if params.has("eye_dx") or params.has("eye_r"):
		norm_params = {
			"eye_dx": snappedf(float(params.get("eye_dx", 0.4)), 0.05),
			"eye_r": snappedf(float(params.get("eye_r", 0.3)), 0.05),
		}
	var key := "%s|%s" % [item.get("id", ""), str(norm_params)]
	if _cache.has(key):
		return _cache[key]
	params = norm_params
	var mk := MeshKit.new()
	mk.jitter = 0.03
	var a: Color = item.colors[0]
	var b: Color = item.colors[1]
	var shape: String = item.get("shape", "")
	var X := Transform3D.IDENTITY
	match shape:
		# --- Hats: origin on top of the head, +Z forward -----------------
		"beanie":
			mk.dome(X.translated(Vector3(0, -0.35, 0)), 0.9, 0.75, a, 6, 16, a.darkened(0.1))
			mk.cylinder(X.translated(Vector3(0, -0.42, 0)), 0.92, 0.92, 0.2, 16, b, false)
			mk.sphere(X.translated(Vector3(0, 0.45, 0)), 0.22, b, 4, 8, 0.15, 1.0)
		"cap":
			mk.dome(X.translated(Vector3(0, -0.3, 0)), 0.82, 0.55, a, 5, 16)
			mk.cylinder(Transform3D(Basis.IDENTITY.scaled(Vector3(0.8, 1, 1.0)), Vector3(0, -0.3, 0.75)), 0.55, 0.55, 0.05, 14, b)
			mk.sphere(X.translated(Vector3(0, 0.26, 0)), 0.08, b, 3, 6)
		"party_hat":
			mk.cylinder(X.translated(Vector3(0, -0.15, 0)), 0.5, 0.02, 1.3, 14, a, true, 3, b)
			for k in 3:
				mk.cylinder(X.translated(Vector3(0, -0.15 + k * 0.38, 0)), 0.48 - k * 0.14, 0.46 - k * 0.14, 0.06, 14, b, false)
			mk.sphere(X.translated(Vector3(0, 1.17, 0)), 0.14, b, 4, 8, 0.2, 2.0)
		"beret":
			mk.cylinder(Transform3D(Basis(Vector3.BACK, 0.25), Vector3(0.1, -0.05, 0)), 0.95, 0.75, 0.25, 16, a, true, 1, a.lightened(0.1))
			mk.cylinder(X.translated(Vector3(0.15, 0.2, 0)), 0.05, 0.02, 0.15, 5, a.darkened(0.2))
		"bow":
			for sx: float in [-1.0, 1.0]:
				mk.sphere(Transform3D(Basis(Vector3.BACK, sx * 0.4).scaled(Vector3(1.0, 0.65, 0.35)), Vector3(sx * 0.42, 0.05, 0.25)), 0.42, a, 5, 10)
			mk.sphere(X.translated(Vector3(0, 0.05, 0.28)), 0.16, b, 4, 8)
		"flower_crown":
			var cols := [a, b, a.lightened(0.3), Color(1, 1, 1)]
			for k in 9:
				var ang := TAU * k / 9.0
				var p := Vector3(cos(ang) * 0.72, -0.2, sin(ang) * 0.72)
				mk.sphere(X.translated(p), 0.18, cols[k % cols.size()], 4, 8, 0.1, k)
				mk.sphere(X.translated(p + Vector3(0, 0.1, 0)), 0.07, Color(1.0, 0.9, 0.4), 3, 6)
			mk.cylinder(X.translated(Vector3(0, -0.28, 0)), 0.72, 0.72, 0.06, 18, Color(0.4, 0.7, 0.35), false)
		"top_hat":
			mk.cylinder(X.translated(Vector3(0, -0.2, 0)), 0.95, 0.95, 0.08, 18, a)
			mk.cylinder(X.translated(Vector3(0, -0.15, 0)), 0.55, 0.6, 1.05, 16, a, true, 1, a.lightened(0.08))
			mk.cylinder(X.translated(Vector3(0, -0.05, 0)), 0.58, 0.58, 0.18, 16, b, false)
		"chef_hat":
			mk.cylinder(X.translated(Vector3(0, -0.25, 0)), 0.62, 0.62, 0.45, 16, a)
			for k in 5:
				var ang := TAU * k / 5.0
				mk.sphere(X.translated(Vector3(cos(ang) * 0.35, 0.45, sin(ang) * 0.35)), 0.42, a, 5, 9)
			mk.sphere(X.translated(Vector3(0, 0.6, 0)), 0.45, a, 5, 9)
		"cowboy_hat":
			mk.cylinder(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 0.85)), Vector3(0, -0.22, 0)), 1.35, 1.25, 0.08, 20, a, true, 1, a.lightened(0.08))
			mk.dome(X.translated(Vector3(0, -0.18, 0)), 0.65, 0.8, a, 5, 16)
			mk.cylinder(X.translated(Vector3(0, -0.14, 0)), 0.66, 0.64, 0.14, 16, b, false)
		"sun_hat":
			mk.cylinder(X.translated(Vector3(0, -0.24, 0)), 1.45, 1.3, 0.06, 22, a, true, 1, a.lightened(0.1))
			mk.dome(X.translated(Vector3(0, -0.2, 0)), 0.68, 0.55, a, 5, 16)
			mk.cylinder(X.translated(Vector3(0, -0.18, 0)), 0.69, 0.69, 0.12, 16, b, false)
			mk.sphere(X.translated(Vector3(0.6, -0.05, 0.35)), 0.18, b, 4, 8)
		"pirate_hat":
			mk.dome(X.translated(Vector3(0, -0.3, 0)), 0.78, 0.6, a, 5, 16)
			# A bicorne: front and back brims that curve round the crown and
			# turn up into points at the sides, with a gold trim.
			var gold := Color(1.0, 0.82, 0.35)
			for side: float in [1.0, -1.0]:
				var n := 12
				for i in n:
					var corners: Array[Vector3] = []
					for j in [i, i + 1]:
						var u: float = lerpf(-1.0, 1.0, float(j) / n)
						var x := u * 1.25
						var y0 := -0.3 + 0.38 * u * u
						var y1 := y0 + 0.8 * (1.0 - u * u) + 0.04
						var z := side * (0.3 - 0.32 * u * u)
						corners.append_array([Vector3(x, y0, z), Vector3(x, y1, z)])
					var col := a.lightened(0.05) if side > 0.0 else a.darkened(0.05)
					var out := Vector3(0, 0, side)
					mk.tri(corners[0], corners[1], corners[2], col, out)
					mk.tri(corners[2], corners[1], corners[3], col, out)
					mk.tri(corners[0], corners[2], corners[1], col, -out)
					mk.tri(corners[2], corners[3], corners[1], col, -out)
					_rim(mk, PackedVector3Array([corners[1] + Vector3(0, 0, side * 0.01), corners[3] + Vector3(0, 0, side * 0.01)]), 0.05, gold)
			mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.12, 0.31)), 0.17, 0.17, 0.04, 10, Color(1, 1, 1))
			mk.sphere(X.translated(Vector3(0, 0.12, 0.34)), 0.08, b, 3, 6)
		"wizard_hat", "witch_hat":
			var brim := 1.0 if shape == "wizard_hat" else 1.25
			mk.cylinder(X.translated(Vector3(0, -0.22, 0)), brim, brim * 0.92, 0.07, 18, a)
			mk.cylinder(X.translated(Vector3(0, -0.18, 0)), 0.6, 0.02, 1.7, 14, a, false, 4, a.lightened(0.1), 0.0, 0.45 if shape == "witch_hat" else 0.25)
			mk.cylinder(X.translated(Vector3(0, -0.14, 0)), 0.58, 0.55, 0.14, 14, b, false)
			for k in 4:
				var ang := TAU * k / 4.0 + 0.3
				mk.sphere(X.translated(Vector3(cos(ang) * 0.38, 0.25 + k * 0.25, sin(ang) * 0.38)), 0.07, b, 3, 6)
		"crown", "tiara":
			var h := 0.55 if shape == "crown" else 0.4
			mk.cylinder(X.translated(Vector3(0, -0.25, 0)), 0.68, 0.7, 0.22, 16, a, false)
			var points := 6 if shape == "crown" else 5
			for k in points:
				var ang := TAU * k / points
				if shape == "tiara" and sin(ang) < -0.2:
					continue
				var p := Vector3(cos(ang) * 0.69, -0.05, sin(ang) * 0.69)
				mk.cylinder(Transform3D(Basis.IDENTITY, p), 0.12, 0.0, h, 4, a)
				mk.sphere(X.translated(p + Vector3(0, h + 0.03, 0)), 0.07, b, 3, 6)
			mk.sphere(X.translated(Vector3(0, -0.12, 0.7)), 0.12, Color(0.9, 0.25, 0.4) if shape == "crown" else Color(0.6, 0.85, 1.0), 4, 8)
		"bunny_ears":
			for sx: float in [-1.0, 1.0]:
				var bs := Basis(Vector3.BACK, -sx * 0.18)
				mk.sphere(Transform3D(bs.scaled(Vector3(0.28, 1.0, 0.14)), Vector3(sx * 0.38, 0.6, -0.05)), 0.75, a, 5, 10)
				mk.sphere(Transform3D(bs.scaled(Vector3(0.16, 0.8, 0.1)), Vector3(sx * 0.38, 0.6, 0.03)), 0.7, b, 4, 8)
			mk.cylinder(X.translated(Vector3(0, -0.22, 0)), 0.72, 0.72, 0.08, 16, a, false)
		"antlers":
			for sx: float in [-1.0, 1.0]:
				var base := Vector3(sx * 0.4, -0.15, -0.05)
				var tip := base + Vector3(sx * 0.35, 0.9, 0.05)
				mk.cylinder(Transform3D(BuiltLandmark.basis_y(tip - base), base), 0.1, 0.06, (tip - base).length(), 6, a)
				for t in 2:
					var bp := base.lerp(tip, 0.45 + t * 0.3)
					var bt := bp + Vector3(sx * 0.35, 0.25, 0.0)
					mk.cylinder(Transform3D(BuiltLandmark.basis_y(bt - bp), bp), 0.06, 0.03, (bt - bp).length(), 5, a)
				mk.sphere(X.translated(tip), 0.09, a.lightened(0.3), 3, 6)
		"halo":
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.55, 0)), 0.62, 0.62, 0.07, 22, a, false)
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.55, 0)), 0.5, 0.5, 0.07, 22, a.lightened(0.3), false)
			for k in 8:
				var ang := TAU * k / 8.0
				mk.sphere(X.translated(Vector3(cos(ang) * 0.56, 0.58, sin(ang) * 0.56)), 0.06, b, 3, 6)
		"propeller":
			mk.dome(X.translated(Vector3(0, -0.3, 0)), 0.8, 0.55, a, 5, 16)
			mk.cylinder(X.translated(Vector3(0, -0.12, 0)), 0.74, 0.62, 0.12, 16, b, false)
			mk.cylinder(X.translated(Vector3(0, 0.24, 0)), 0.04, 0.04, 0.2, 5, Color(0.6, 0.6, 0.6))
			for k in 2:
				mk.box(Transform3D(Basis(Vector3.UP, k * PI * 0.5 + 0.3), Vector3(0, 0.45, 0)), Vector3(1.1, 0.03, 0.16), b)
		"viking":
			mk.dome(X.translated(Vector3(0, -0.35, 0)), 0.86, 0.78, a, 6, 16, a.darkened(0.2))
			mk.cylinder(X.translated(Vector3(0, -0.38, 0)), 0.88, 0.88, 0.16, 16, b, false)
			for sx: float in [-1.0, 1.0]:
				var base := Vector3(sx * 0.72, -0.05, 0)
				mk.cylinder(Transform3D(BuiltLandmark.basis_y(Vector3(sx * 0.7, 1.0, 0)), base), 0.16, 0.0, 0.75, 6, Color(1.0, 0.97, 0.88))
		"headphones":
			mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, -0.4, 0.05)), 0.95, 0.95, 0.12, 18, a, false, 1, a, 0.0)
			for sx: float in [-1.0, 1.0]:
				mk.cylinder(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(sx * 0.95, -0.55, 0)), 0.32, 0.32, 0.22, 12, a, true, 1, b)
		"santa_hat":
			mk.cylinder(Transform3D(Basis(Vector3.BACK, 0.0), Vector3(0, -0.2, 0)), 0.7, 0.05, 1.1, 14, a, true, 3, a, 0.0, 0.6)
			mk.cylinder(X.translated(Vector3(0, -0.32, 0)), 0.75, 0.75, 0.22, 16, b)
			mk.sphere(X.translated(Vector3(0.6, 0.82, 0)), 0.18, b, 4, 8, 0.15, 1.0)
		# --- Face: origin between the eyes, in front of them -------------
		"round_glasses", "sunglasses", "goggles", "heart_glasses", "star_glasses", "monocle":
			var dx: float = params.get("eye_dx", 0.42)
			var er: float = params.get("eye_r", 0.3) * (1.35 if shape != "monocle" else 1.4)
			var lens := Color(0.15, 0.15, 0.2) if shape == "sunglasses" else Color(0.7, 0.9, 1.0)
			var sides: Array[float] = [-1.0, 1.0]
			if shape == "monocle":
				sides = [1.0]
			for sx in sides:
				var c := Vector3(sx * dx, 0, 0.02)
				var bx := Basis(Vector3.RIGHT, PI * 0.5)
				# Open wire rims so her sparkly eyes show through (only
				# sunglasses keep a dark lens).
				var outline := PackedVector3Array()
				var pts := 40
				for k in pts:
					var t := TAU * k / pts
					var o: Vector2
					if shape == "heart_glasses":
						o = Vector2(pow(sin(t), 3.0) * 16.0, 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) / 15.0 * er * 1.05
					elif shape == "star_glasses":
						var rr := er * lerpf(0.7, 1.35, pow(0.5 + 0.5 * cos(t * 5.0), 2.0))
						o = Vector2(cos(t + PI * 0.5), sin(t + PI * 0.5)) * rr
					else:
						o = Vector2(cos(t), sin(t)) * er
					outline.append(c + Vector3(o.x, o.y, -0.03))
				_rim(mk, outline, 0.055, a)
				if shape == "sunglasses":
					mk.cylinder(Transform3D(bx, c + Vector3(0, 0, -0.025)), er * 0.95, er * 0.95, 0.04, 14, lens)
				if shape == "monocle":
					mk.cylinder(Transform3D(Basis.IDENTITY, c + Vector3(er * 0.7, -er * 2.2, 0)), 0.015, 0.015, er * 1.6, 3, b)
			if shape != "monocle":
				mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0.0)), Vector3(dx * 0.9, 0.06, 0.05), a)
				for sx: float in [-1.0, 1.0]:
					mk.box(Transform3D(Basis.IDENTITY, Vector3(sx * (dx + er * 0.95), 0.02, -0.4)), Vector3(0.05, 0.05, 0.8), a)
			if shape == "goggles":
				mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.12, -0.55)), 1.0, 1.0, 0.22, 18, b, false)
		"eye_patch":
			var dx: float = params.get("eye_dx", 0.42)
			var er: float = params.get("eye_r", 0.3)
			mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 0.3)), Vector3(dx, 0, 0.03)), er * 1.35, a, 5, 10)
			# Strap: a band round the head (axis up, tipped toward the patch side).
			mk.cylinder(Transform3D(Basis(Vector3.BACK, 0.35), Vector3(0, 0.12, -0.55)), 1.0, 1.0, 0.08, 20, a.lightened(0.1), false)
			# A tiny gold stud (not a glowing red dot).
			mk.sphere(X.translated(Vector3(dx + er * 0.35, er * 0.45, 0.08)), er * 0.12, Color(1.0, 0.82, 0.35), 3, 6)
		"mask":
			var dx: float = params.get("eye_dx", 0.42)
			var er: float = params.get("eye_r", 0.3)
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, -0.02)), Vector3(dx * 2.0 + er * 2.6, er * 1.9, 0.06), a)
			for sx: float in [-1.0, 1.0]:
				mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sx * dx, 0, 0.01)), er * 0.75, er * 0.75, 0.05, 10, Color(0.08, 0.08, 0.1))
			for sx: float in [-1.0, 1.0]:
				mk.box(Transform3D(Basis(Vector3.BACK, sx * 0.5), Vector3(sx * (dx + er * 1.6), -er * 0.6, -0.25)), Vector3(0.08, er * 1.4, 0.06), b)
		# --- Neck: origin at the neck, a ring of radius ~0.8 ------------
		"scarf":
			for k in 2:
				mk.cylinder(X.translated(Vector3(0, -0.12 + k * 0.2, 0)), 0.86, 0.82, 0.22, 16, [a, b][k], false)
			mk.box(Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0.35, -0.55, 0.78)), Vector3(0.32, 0.8, 0.1), a)
			mk.box(Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0.35, -0.75, 0.82)), Vector3(0.33, 0.14, 0.11), b)
		"bow_tie":
			mk.cylinder(X.translated(Vector3(0, -0.05, 0)), 0.8, 0.8, 0.1, 16, a.darkened(0.2), false)
			for sx: float in [-1.0, 1.0]:
				mk.cylinder(Transform3D(Basis(Vector3.BACK, -sx * PI * 0.5), Vector3(sx * 0.02, 0, 0.82)), 0.0, 0.26, 0.42, 6, a)
			mk.sphere(X.translated(Vector3(0, 0, 0.84)), 0.1, b, 3, 6)
		"bell_collar":
			mk.cylinder(X.translated(Vector3(0, -0.06, 0)), 0.82, 0.82, 0.13, 16, a, false)
			mk.sphere(X.translated(Vector3(0, -0.25, 0.83)), 0.17, Color(1.0, 0.82, 0.3), 4, 8)
		"bandana":
			mk.cylinder(X.translated(Vector3(0, -0.08, 0)), 0.84, 0.8, 0.18, 16, a, false)
			mk.tri(Vector3(-0.55, -0.05, 0.64), Vector3(0.55, -0.05, 0.64), Vector3(0, -0.75, 0.8), a, Vector3(0, 0, 1))
			for k in 4:
				mk.sphere(X.translated(Vector3(-0.3 + k * 0.2, -0.25 - (k % 2) * 0.15, 0.75)), 0.04, b, 2, 4)
		"pearls":
			for k in 16:
				var ang := TAU * k / 16.0
				mk.sphere(X.translated(Vector3(cos(ang) * 0.82, -0.08 - 0.12 * maxf(0.0, sin(ang)), sin(ang) * 0.82)), 0.09, a.lightened(0.1), 3, 6)
		"ruff":
			for k in 14:
				var ang := TAU * k / 14.0
				mk.sphere(Transform3D(Basis(Vector3.UP, -ang).scaled(Vector3(0.3, 0.6, 0.9)), Vector3(cos(ang) * 0.85, 0, sin(ang) * 0.85)), 0.35, a if k % 2 == 0 else b, 3, 6)
		"lei":
			var cols := [a, b, a.lightened(0.25), Color(1, 1, 1)]
			for k in 12:
				var ang := TAU * k / 12.0
				mk.sphere(X.translated(Vector3(cos(ang) * 0.84, -0.12 - 0.2 * maxf(0.0, sin(ang)), sin(ang) * 0.84)), 0.16, cols[k % cols.size()], 4, 7, 0.15, k)
		# --- Back: origin on top of the back, units = body radius --------
		"fairy_wings", "butterfly_wings", "angel_wings", "bat_wings":
			for sx: float in [-1.0, 1.0]:
				var root := Vector3(sx * 0.15, 0.05, 0)
				if shape == "angel_wings":
					for k in 4:
						var p := root + Vector3(sx * (0.35 + k * 0.28), 0.25 + k * 0.12, -0.2 - k * 0.08)
						mk.sphere(Transform3D(Basis(Vector3.BACK, sx * 0.4).scaled(Vector3(1.0, 0.35, 0.12)), p), 0.45 - k * 0.05, a.lightened(0.1 * k), 4, 8)
				elif shape == "bat_wings":
					var t1 := root + Vector3(sx * 1.3, 0.55, -0.15)
					var t2 := root + Vector3(sx * 1.1, -0.15, -0.15)
					var t3 := root + Vector3(sx * 0.6, -0.25, -0.1)
					mk.tri(root, t1, t2, a, Vector3(0, 0, 1))
					mk.tri(root, t2, t1, a.darkened(0.2), Vector3(0, 0, -1))
					mk.tri(root, t2, t3, a, Vector3(0, 0, 1))
					mk.tri(root, t3, t2, a.darkened(0.2), Vector3(0, 0, -1))
				else:
					var up := Basis(Vector3.BACK, sx * -0.5).scaled(Vector3(0.75, 1.0, 0.1))
					mk.sphere(Transform3D(up, root + Vector3(sx * 0.55, 0.45, -0.15)), 0.55, a, 5, 10)
					mk.sphere(Transform3D(Basis(Vector3.BACK, sx * 0.6).scaled(Vector3(0.6, 0.8, 0.1)), root + Vector3(sx * 0.45, -0.15, -0.15)), 0.4, b if shape == "butterfly_wings" else a.lightened(0.2), 4, 8)
		"cape":
			mk.box(Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, -0.15, -0.7)), Vector3(1.6, 0.06, 1.8), a, a.lightened(0.1))
			mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.0, 0.3)), 0.12, 0.12, 0.05, 8, b)
		"backpack":
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.25, -0.35)), Vector3(0.9, 0.7, 0.55), a, a.lightened(0.1))
			mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.12, -0.05)), Vector3(0.6, 0.35, 0.1), b)
			mk.dome(Transform3D(Basis.IDENTITY, Vector3(0, 0.6, -0.35)), 0.45, 0.2, a.darkened(0.1), 3, 10)
		"tutu":
			for k in 3:
				mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.85 + k * 0.08, -0.6)), 1.25 - k * 0.15, 1.05 - k * 0.15, 0.1, 18, [a, b, a.lightened(0.2)][k], true, 1, Color(0, 0, 0, 0), 0.15)
		"jetpack":
			for sx: float in [-1.0, 1.0]:
				mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx * 0.28, -0.1, -0.45)), 0.22, 0.22, 0.75, 10, a, true, 1, b)
				mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx * 0.28, 0.65, -0.45)), 0.22, 0.0, 0.25, 10, b)
				mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx * 0.28, -0.25, -0.45)), 0.12, 0.16, 0.15, 8, Color(0.3, 0.3, 0.35))
		"shell":
			mk.dome(Transform3D(Basis.IDENTITY, Vector3(0, -0.25, -0.5)), 1.05, 0.65, a, 5, 12, a.darkened(0.2))
			for k in 6:
				var ang := TAU * k / 6.0
				mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(1, 0.35, 1)), Vector3(cos(ang) * 0.55, 0.2, sin(ang) * 0.55 - 0.5)), 0.25, b, 3, 7)
		_:
			# Coats and unknown shapes: a little sparkle star.
			mk.sphere(X, 0.5, a, 4, 8)
	var mesh := mk.commit()
	if _cache.size() >= MAX_CACHE:
		_cache.clear()
	_cache[key] = mesh
	return mesh

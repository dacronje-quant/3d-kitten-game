class_name Text3D
extends RefCounted
## Balloon letters for signs, arches and podiums: the WhiskerGlyphs strokes blown
## up into fat 3D tubes on a darker backing, lit by the sun like any other toy.
## Also the gold cup, medals and crown used in the world and in the menus.

static var _meshes: Dictionary = {}


## A sign of `text`, capitals `height` metres tall, centred on its origin and
## facing +Z. `max_width` shrinks long titles to fit (0 = as wide as it likes).
static func make(text: String, height: float, face: Color, back: Color, depth := 0.16, max_width := 0.0, glow := 0.12) -> Node3D:
	var root := Node3D.new()
	root.name = "Text3D"
	var key := "%s|%s|%s|%.2f" % [text, face.to_html(), back.to_html(), depth / maxf(height, 0.01)]
	if not _meshes.has(key):
		_meshes[key] = _build(text, face, back, clampf(depth / maxf(height, 0.01) * 7.0, 0.8, 2.2))
	var mesh: ArrayMesh = _meshes[key]
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(glow)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("keep_mat", true)
	root.add_child(mi)
	var unit := height / (WhiskerGlyphs.CAP + WhiskerGlyphs.BOLD)
	var w := mesh.get_aabb().size.x * unit
	root.scale = Vector3.ONE * (unit * (minf(1.0, max_width / w) if max_width > 0.0 else 1.0))
	return root


const TOY_SHADER := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
// Glossy toy plastic painted by vertex colour. A little of the colour glows by
// itself, so yellows and whites stay sunny on the shady side.
uniform float glow = 0.12;
uniform float rough = 0.35;
void fragment() {
	vec3 c = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.55;
	RIM = 0.25;
	RIM_TINT = 0.5;
	EMISSION = c * glow;
}
"""
static var _toy_sh: Shader
static var _toys: Dictionary = {}


## The shared toy plastic for this much glow (0.12 = props, 0.4 = signs).
static func toy(glow := 0.12, rough := 0.35) -> ShaderMaterial:
	var key := Vector2(glow, rough)
	if not _toys.has(key):
		if _toy_sh == null:
			_toy_sh = Shader.new()
			_toy_sh.code = TOY_SHADER
		var m := ShaderMaterial.new()
		m.shader = _toy_sh
		m.set_shader_parameter("glow", glow)
		m.set_shader_parameter("rough", rough)
		_toys[key] = m
	return _toys[key]


static func _mat(glow: float) -> Material:
	return toy(snappedf(0.16 + glow * 1.1, 0.02), 0.25)


## In glyph units (see WhiskerGlyphs), centred on x = 0 and the middle of a capital.
static func _build(text: String, face: Color, back: Color, bulge: float) -> ArrayMesh:
	var total := 0.0
	for i in text.length():
		total += WhiskerGlyphs.advance(text[i]) + (WhiskerGlyphs.kern(text[i], text[i + 1]) if i + 1 < text.length() else 0.0)
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var r := WhiskerGlyphs.BOLD * 0.5
	var x := -total * 0.5 + r + 0.42
	for i in text.length():
		var ch := text[i]
		var g := WhiskerGlyphs.glyph(ch)
		if not g.is_empty():
			for st: PackedVector2Array in g[1]:
				for part in _split(st):
					var pts := PackedVector2Array()
					for p: Vector2 in part:
						pts.append(p + Vector2(x, -WhiskerGlyphs.CAP * 0.5))
					_tube(mk, pts, r + 0.62, bulge * 0.55, -bulge * 0.62, back, back.darkened(0.2), 8)
					_tube(mk, pts, r, bulge * 0.95, 0.0, face.lightened(0.10), face.darkened(0.10), 10)
		x += WhiskerGlyphs.advance(ch) + (WhiskerGlyphs.kern(ch, text[i + 1]) if i + 1 < text.length() else 0.0)
	return mk.commit()


## Cuts a stroke at its sharp corners (each piece gets round ends that overlap)
## and thins out the points along its curves.
static func _split(st: PackedVector2Array) -> Array:
	if st.size() < 3:
		return [st]
	var out: Array = []
	var cur := PackedVector2Array([st[0]])
	var skipped := 0
	for i in range(1, st.size() - 1):
		var a := (st[i] - st[i - 1]).normalized()
		var b := (st[i + 1] - st[i]).normalized()
		var turn := absf(a.angle_to(b))
		if turn > 0.65:
			cur.append(st[i])
			out.append(cur)
			cur = PackedVector2Array([st[i]])
			skipped = 0
		elif turn > 0.30 or skipped >= 1 or st[i].distance_to(st[i - 1]) > 1.5:
			cur.append(st[i])
			skipped = 0
		else:
			skipped += 1
	cur.append(st[st.size() - 1])
	out.append(cur)
	return out


## A tube along `pts` (in the XY plane), `r` thick across and `rz` deep, with
## round ends. Coloured from `hi` at the top of a capital to `lo` at its foot.
static func _tube(mk: MeshKit, pts: PackedVector2Array, r: float, rz: float, z: float, hi: Color, lo: Color, sides: int) -> void:
	var rings: Array = []   # [centre, tangent, radius scale, push along the tangent]
	var n := pts.size()
	if n == 1 or (n == 2 and pts[0].distance_to(pts[1]) < 0.01):
		for k in 7:
			var a := lerpf(-PI * 0.5, PI * 0.5, float(k) / 6.0)
			rings.append([pts[0], Vector2.UP, cos(a), sin(a)])
	else:
		var t0 := (pts[1] - pts[0]).normalized()
		for k in 3:
			var a := lerpf(-PI * 0.5, 0.0, float(k) / 3.0)
			rings.append([pts[0], t0, cos(a), sin(a)])
		for i in n:
			var t := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
			rings.append([pts[i], t, 1.0, 0.0])
		var t1 := (pts[n - 1] - pts[n - 2]).normalized()
		for k in range(1, 4):
			var a := lerpf(0.0, PI * 0.5, float(k) / 3.0)
			rings.append([pts[n - 1], t1, cos(a), sin(a)])
	var base := mk.verts.size()
	for rg in rings:
		var t: Vector2 = rg[1]
		var side := Vector2(-t.y, t.x)
		var c: Vector2 = rg[0] + t * float(rg[3]) * r
		for k in sides + 1:
			var a := TAU * float(k) / sides
			var off := side * cos(a) * r * float(rg[2])
			var p := Vector3(c.x + off.x, c.y + off.y, z + sin(a) * rz * float(rg[2]))
			var nm := Vector3(side.x * cos(a) * float(rg[2]) + t.x * float(rg[3]), side.y * cos(a) * float(rg[2]) + t.y * float(rg[3]), sin(a) * float(rg[2]) * r / maxf(rz, 0.05)).normalized()
			var u := clampf((p.y + WhiskerGlyphs.CAP * 0.5) / WhiskerGlyphs.CAP, 0.0, 1.0)
			mk.add_vertex(p, nm, lo.lerp(hi, u))
	for j in rings.size() - 1:
		for k in sides:
			var a := base + j * (sides + 1) + k
			var b := a + 1
			var c := a + sides + 1
			var nn := mk.normals[a] + mk.normals[c + 1]
			mk.add_tri_idx(a, b, c + 1, nn)
			mk.add_tri_idx(a, c + 1, c, nn)


## A golden cup with cat-ear handles and a star on the front (1 unit is about
## half its height). Used on the start arches, the podium and in the menus.
static func trophy(col := Color(0.98, 0.72, 0.16), star := Color(1.0, 0.97, 0.86)) -> Node3D:
	var root := Node3D.new()
	root.name = "Trophy"
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var dark := col.darkened(0.34)
	var light := col.lightened(0.28)
	# Plinth, stem and bowl, turned like a real cup.
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -1.0, 0)), 0.62, 0.56, 0.20, 24, dark)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.80, 0)), 0.50, 0.42, 0.12, 24, col)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.68, 0)), 0.40, 0.12, 0.22, 24, col)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.46, 0)), 0.12, 0.15, 0.18, 16, col)
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, -0.40, 0)), 0.20, light, 8, 16, 0.0, 0.0, 0.6)
	var prof := [[-0.30, 0.16], [-0.18, 0.42], [0.02, 0.60], [0.30, 0.70], [0.62, 0.74], [0.80, 0.76]]
	for i in prof.size() - 1:
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, prof[i][0], 0)), prof[i][1], prof[i + 1][1], prof[i + 1][0] - prof[i][0], 28, col.lerp(light, float(i) / 5.0), false)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.78, 0)), 0.83, 0.83, 0.13, 28, light)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.915, 0)), 0.70, 0.70, 0.005, 24, dark)
	# Cat ears on the rim, and curly handles.
	for sx: float in [-1.0, 1.0]:
		var ear := Transform3D(Basis(Vector3.BACK, -sx * 0.24), Vector3(sx * 0.52, 0.86, 0))
		mk.cylinder(ear, 0.25, 0.05, 0.46, 18, light, false)
		mk.sphere(Transform3D(Basis.IDENTITY, ear * Vector3(0, 0.46, 0)), 0.055, light, 6, 10)
		for sz: float in [-1.0, 1.0]:
			mk.sphere(Transform3D(ear.basis * Basis.from_scale(Vector3(0.62, 1.25, 0.35)), ear * Vector3(0, 0.15, sz * 0.14)), 0.135, Color(1.0, 0.60, 0.66), 8, 12)
		var last := Vector3.ZERO
		for k in 13:
			var a := lerpf(-1.25, 1.65, float(k) / 12.0)
			var p := Vector3(sx * (0.66 + cos(a) * 0.38), 0.26 + sin(a) * 0.38, 0)
			if k > 0:
				var d := p - last
				mk.cylinder(Transform3D(BuiltLandmark.basis_y(d), last), 0.085, 0.085, d.length() * 1.08, 10, col)
			last = p
		mk.sphere(Transform3D(Basis.IDENTITY, last), 0.12, light, 6, 10)
	var mi := mk.make_instance(root, "Cup", false)
	mi.material_override = gold_material()
	var st := MeshInstance3D.new()
	st.mesh = star_mesh(0.30, 0.10)
	st.material_override = _plain(star, 0.25)
	st.position = Vector3(0, 0.30, 0.70)
	st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(st)
	return root


## Place medal (1 gold, 2 silver, 3 bronze): a coin with a raised number on a ribbon.
static func medal(tier: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Medal"
	var col: Color = [Color(0.98, 0.72, 0.16), Color(0.80, 0.86, 0.95), Color(0.86, 0.54, 0.30)][clampi(tier - 1, 0, 2)]
	var rib: Color = [Color(0.96, 0.40, 0.50), Color(0.24, 0.70, 0.96), Color(0.24, 0.78, 0.56)][clampi(tier - 1, 0, 2)]
	var rk := MeshKit.new()
	rk.jitter = 0.0
	for sx: float in [-1.0, 1.0]:
		var b := Basis(Vector3.BACK, sx * 0.30)
		rk.box(Transform3D(b, Vector3(sx * 0.30, 0.98, -0.06)), Vector3(0.36, 0.95, 0.05), rib if sx < 0 else rib.darkened(0.12))
		rk.box(Transform3D(b, Vector3(sx * 0.30, 0.98, -0.05)), Vector3(0.11, 0.95, 0.05), Color(1, 1, 1))
	var rmi := rk.make_instance(root, "Ribbon", false)
	rmi.material_override = _vertex_mat(0.6)
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var face := Basis(Vector3.RIGHT, PI * 0.5)
	mk.cylinder(Transform3D(face, Vector3(0, 0, -0.10)), 0.78, 0.78, 0.18, 40, col.darkened(0.12), true, 1, col)
	# Raised rim and a scalloped edge of little balls.
	for k in 40:
		var a := TAU * float(k) / 40.0
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.76, sin(a) * 0.76, 0.04)), 0.085, col.lightened(0.18), 5, 8)
	mk.cylinder(Transform3D(face, Vector3(0, 0, 0.06)), 0.60, 0.56, 0.05, 36, col.lightened(0.10))
	var mi := mk.make_instance(root, "Coin", false)
	mi.material_override = gold_material()
	var num := make(str(tier), 0.70, Color(1.0, 0.99, 0.94), col.darkened(0.45), 0.14, 0.0, 0.1)
	num.position = Vector3(0, 0, 0.17)
	root.add_child(num)
	return root


## A royal crown with gems.
static func crown(col := Color(1.0, 0.78, 0.22)) -> Node3D:
	var root := Node3D.new()
	root.name = "Crown"
	var mk := MeshKit.new()
	mk.jitter = 0.0
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.42, 0)), 0.92, 0.96, 0.18, 36, col.lightened(0.18))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.26, 0)), 0.90, 0.98, 0.34, 36, col)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.06, 0)), 1.0, 1.02, 0.08, 36, col.lightened(0.18))
	for k in 6:
		var a := TAU * (float(k) + 0.5) / 6.0
		var o := Vector3(cos(a), 0, sin(a))
		var b := Basis(Vector3(-sin(a), 0, cos(a)), Vector3.UP, o)
		mk.prism(Transform3D(b, o * 0.98 + Vector3(0, 0.10, 0)), Vector3(0.82, 0.66, 0.14), col)
		mk.sphere(Transform3D(Basis.IDENTITY, o * 0.98 + Vector3(0, 0.80, 0)), 0.14, col.lightened(0.3), 8, 12)
	root.add_child(_gold_inst(mk))
	var gm := MeshKit.new()
	gm.jitter = 0.0
	var gems := [Color(0.98, 0.34, 0.46), Color(0.26, 0.74, 1.0), Color(0.30, 0.86, 0.56)]
	for k in 6:
		var a := TAU * (float(k) + 0.5) / 6.0
		gm.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.97, -0.08, sin(a) * 0.97)), 0.15, gems[k % 3], 6, 10)
	var gi := gm.make_instance(root, "Gems", false)
	gi.material_override = _vertex_mat(0.08)
	return root


static func _gold_inst(mk: MeshKit) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	mi.material_override = gold_material()
	return mi


static var _gold: StandardMaterial3D

## Shiny vertex-coloured metal that still reads bright without reflections.
static func gold_material() -> StandardMaterial3D:
	if _gold == null:
		_gold = StandardMaterial3D.new()
		_gold.vertex_color_use_as_albedo = true
		_gold.vertex_color_is_srgb = true
		_gold.metallic = 0.28
		_gold.roughness = 0.20
		_gold.metallic_specular = 0.7
		_gold.rim_enabled = true
		_gold.rim = 0.5
		_gold.rim_tint = 0.4
		_gold.emission_enabled = true
		_gold.emission = Color(0.42, 0.20, 0.02)
		_gold.emission_energy_multiplier = 0.75
	return _gold


static func _vertex_mat(rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rough
	return m


static func _plain(col: Color, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.3
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = glow
	return m


## A puffy five-point star facing +Z.
static func star_mesh(r: float, depth: float) -> ArrayMesh:
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var pts: Array[Vector3] = []
	for i in 10:
		var a := TAU * float(i) / 10.0 + PI * 0.5
		var rr := r if i % 2 == 0 else r * 0.50
		pts.append(Vector3(cos(a) * rr, sin(a) * rr, 0.0))
	for i in 10:
		var a := pts[i]
		var b := pts[(i + 1) % 10]
		mk.tri(a, b, Vector3(0, 0, depth), Color.WHITE, Vector3(0, 0, 1))
		mk.tri(a, b, Vector3(0, 0, -depth), Color.WHITE, Vector3(0, 0, -1))
	return mk.commit()

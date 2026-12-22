class_name OutfitMesh
extends RefCounted
## High-craft procedural garment & accessory mesh builder for Whisker Isles.
## Emits up to 2 surfaces into one ArrayMesh:
##   - Opaque surface using outfit_material.gdshader (11 PBR craft materials + 8 patterns)
##   - Optional translucent surface using outfit_translucent.gdshader (lenses, wings, tulle, aura)
## Every vertex carries smooth normals, analytical tangents (for bump mapping),
## parametric UVs, sRGB albedo + linear AO, and optional 4-bone skinning weights.

enum Mat {
	CLOTH,
	KNIT,
	VELVET_FELT,
	LEATHER,
	METAL,
	GEM_PEARL,
	GLOSS_ENAMEL,
	STRAW,
	PLUSH_FUR,
	SATIN_SILK,
	FEATHER_HORN,
}

enum Pat {
	NONE,
	POLKA_DOTS,
	STRIPES,
	STARS_MOONS,
	PLAID,
	STITCHING,
	GOLD_TRIM,
	HEX_SCUTE,
}

enum Trans {
	CLEAR_LENS,
	SUNGLASSES_LENS,
	FAIRY_WING,
	TULLE,
	HALO_AURA,
	SPACE_BUBBLE,
}

const OPAQUE_SHADER := preload("res://world/outfits/outfit_material.gdshader")
const TRANS_SHADER := preload("res://world/outfits/outfit_translucent.gdshader")

static var _opaque_mat: ShaderMaterial
static var _trans_mat: ShaderMaterial


class _Bucket:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var bi := PackedInt32Array()
	var bw := PackedFloat32Array()
	var indices := PackedInt32Array()

	func is_empty() -> bool:
		return indices.is_empty()


var _opaque := _Bucket.new()
var _trans := _Bucket.new()

# Current active material style.
var _mat_id := 0.0
var _pat_id := 0.0
var _scale := 8.0
var _sec_col := Color.WHITE
var _glow := 0.0
var _pat_metal := 0.0
var _translucent := false
var _skin_fn: Callable = Callable()


static func opaque_material() -> ShaderMaterial:
	if _opaque_mat == null:
		_opaque_mat = ShaderMaterial.new()
		_opaque_mat.shader = OPAQUE_SHADER
	return _opaque_mat


static func translucent_material() -> ShaderMaterial:
	if _trans_mat == null:
		_trans_mat = ShaderMaterial.new()
		_trans_mat.shader = TRANS_SHADER
	return _trans_mat


func set_style(mat: int, pat := 0, scale := 8.0, sec_col := Color.WHITE,
		glow := 0.0, pat_metal := 0.0, translucent := false) -> void:
	_mat_id = float(mat)
	_pat_id = float(pat)
	_scale = scale
	_sec_col = sec_col
	_glow = glow
	_pat_metal = pat_metal
	_translucent = translucent


func set_skin_func(fn: Callable) -> void:
	_skin_fn = fn


func clear_skin_func() -> void:
	_skin_fn = Callable()


func _bucket() -> _Bucket:
	return _trans if _translucent else _opaque


func add_vertex(p: Vector3, n: Vector3, uv: Vector2, col: Color, tangent: Vector3, ao := 1.0) -> int:
	var b := _bucket()
	var nn := n.normalized() if n.length_squared() > 1e-12 else Vector3.UP
	var t := tangent - nn * tangent.dot(nn)
	if t.length_squared() < 1e-8:
		var ref := Vector3.RIGHT if absf(nn.x) < 0.9 else Vector3.BACK
		t = ref.cross(nn)
	t = t.normalized()
	b.verts.append(p)
	b.normals.append(nn)
	b.tangents.append(t.x)
	b.tangents.append(t.y)
	b.tangents.append(t.z)
	b.tangents.append(1.0)
	b.uvs.append(uv)
	b.colors.append(Color(col.r, col.g, col.b, clampf(ao, 0.35, 1.0)))
	b.c0.append(_mat_id)
	b.c0.append(_pat_id)
	b.c0.append(_scale)
	b.c0.append(_glow)
	b.c1.append(_sec_col.r)
	b.c1.append(_sec_col.g)
	b.c1.append(_sec_col.b)
	b.c1.append(_pat_metal)
	if _skin_fn.is_valid():
		var w: Array = _skin_fn.call(p)
		var total := 0.0
		for k in range(1, w.size(), 2):
			total += float(w[k])
		var inv := 1.0 / maxf(total, 1e-6)
		for k in 4:
			if k * 2 + 1 < w.size():
				b.bi.append(int(w[k * 2]))
				b.bw.append(float(w[k * 2 + 1]) * inv)
			else:
				b.bi.append(0)
				b.bw.append(0.0)
	return b.verts.size() - 1


## Adds a triangle facing `hint_n` (Godot treats clockwise as the front face).
func add_tri(a: int, b: int, c: int, hint_n: Vector3) -> void:
	var bk := _bucket()
	var cr := (bk.verts[b] - bk.verts[a]).cross(bk.verts[c] - bk.verts[a])
	if cr.length_squared() < 1e-22:
		return
	if cr.dot(hint_n) > 0.0:
		bk.indices.append(a)
		bk.indices.append(c)
		bk.indices.append(b)
	else:
		bk.indices.append(a)
		bk.indices.append(b)
		bk.indices.append(c)


func add_quad(a: int, b: int, c: int, d: int, hint_n: Vector3) -> void:
	add_tri(a, b, c, hint_n)
	add_tri(a, c, d, hint_n)


static func _hash3(p: Vector3) -> float:
	var h := sin(p.dot(Vector3(12.9898, 78.233, 37.719))) * 43758.5453
	return h - floorf(h)


# ---------------------------------------------------------------------------
# 1. Lathe (revolved 2D profile with ellipse, bend, wave & ear cutouts)
# ---------------------------------------------------------------------------

## Revolves a profile of Vector2(radius, y) around local +Y.
## opts keys (all optional):
##   ellip: Vector2(rx_scale, rz_scale)
##   u_rep, v_rep: float UV repeats
##   ao_bot, ao_top: float
##   top_col: Color (gradient from col at bottom to top_col at top)
##   bend: Vector2(bx, bz) progressive quadratic bend toward top
##   wave_amp, wave_freq, wave_phase: float brim wave along circumference
##   cap_bottom, cap_top: bool
##   ear_cutouts: Dictionary {x, z, rx, lift, y_max}
func lathe(xf: Transform3D, profile: Array, segs: int, col: Color, opts := {}) -> void:
	var n_prof := profile.size()
	if n_prof < 2 or segs < 3:
		return
	var ellip: Vector2 = opts.get("ellip", Vector2.ONE)
	var u_rep: float = float(opts.get("u_rep", 1.0))
	var v_rep: float = float(opts.get("v_rep", 1.0))
	var ao_bot: float = float(opts.get("ao_bot", 0.85))
	var ao_top: float = float(opts.get("ao_top", 1.0))
	var top_col: Color = opts.get("top_col", col)
	var bend: Vector2 = opts.get("bend", Vector2.ZERO)
	var wave_amp: float = float(opts.get("wave_amp", 0.0))
	var wave_freq: float = float(opts.get("wave_freq", 2.0))
	var wave_phase: float = float(opts.get("wave_phase", 0.0))
	var cap_bot: bool = bool(opts.get("cap_bottom", false))
	var cap_top: bool = bool(opts.get("cap_top", false))
	var ear_cut: Dictionary = opts.get("ear_cutouts", {})

	# Compute cumulative arc length along profile for even V mapping.
	var v_arc := PackedFloat32Array()
	v_arc.resize(n_prof)
	v_arc[0] = 0.0
	for j in range(1, n_prof):
		var p0: Vector2 = profile[j - 1]
		var p1: Vector2 = profile[j]
		v_arc[j] = v_arc[j - 1] + p0.distance_to(p1)
	var total_arc := maxf(v_arc[n_prof - 1], 1e-5)

	# Tangent along profile for smooth outward normals.
	var p_nrm := PackedVector2Array()
	p_nrm.resize(n_prof)
	for j in n_prof:
		var a: Vector2 = profile[maxi(j - 1, 0)]
		var b_pt: Vector2 = profile[mini(j + 1, n_prof - 1)]
		var dp := b_pt - a
		if dp.length_squared() < 1e-12:
			p_nrm[j] = Vector2(1.0, 0.0)
		else:
			# Rotate (dr, dy) -> (dy, -dr) points outward for ascending y.
			p_nrm[j] = Vector2(dp.y, -dp.x).normalized()

	var base := _bucket().verts.size()
	var ear_has := not ear_cut.is_empty()
	var ear_x: float = float(ear_cut.get("x", 0.5))
	var ear_z: float = float(ear_cut.get("z", 0.0))
	var ear_rx: float = maxf(float(ear_cut.get("rx", 0.28)), 0.05)
	var ear_lift: float = float(ear_cut.get("lift", 0.22))
	var ear_ymax: float = float(ear_cut.get("y_max", 0.0))

	for j in n_prof:
		var pt: Vector2 = profile[j]
		var t := v_arc[j] / total_arc
		var r := pt.x
		var y := pt.y
		var pn := p_nrm[j]
		var c := col.lerp(top_col, t)
		var ao := lerpf(ao_bot, ao_top, t)
		var b_off := Vector3(bend.x * t * t, 0.0, bend.y * t * t)
		for i in segs + 1:
			var u := float(i) / segs
			var ang := TAU * float(i % segs) / segs
			var ca := cos(ang)
			var sa := sin(ang)
			var lx := ca * r * ellip.x
			var lz := sa * r * ellip.y
			var ly := y + wave_amp * cos(ang * wave_freq + wave_phase) * (1.0 - t * 0.65)
			if ear_has and y <= ear_ymax:
				var y_w := clampf(1.0 - (y - (profile[0] as Vector2).y) / maxf(ear_ymax - (profile[0] as Vector2).y, 0.05), 0.0, 1.0)
				for side: float in [-1.0, 1.0]:
					var d2 := pow((lx - side * ear_x) / ear_rx, 2.0) + pow((lz - ear_z) / (ear_rx * 1.15), 2.0)
					if d2 < 1.0:
						var arch := cos(sqrt(d2) * PI * 0.5)
						ly += ear_lift * arch * arch * y_w
			var local_p := Vector3(lx, ly, lz) + b_off
			var local_n := Vector3(ca * pn.x / maxf(ellip.x, 0.001), pn.y, sa * pn.x / maxf(ellip.y, 0.001))
			if local_n.length_squared() < 1e-8:
				local_n = Vector3.UP
			var local_t := Vector3(-sa * ellip.x, 0.0, ca * ellip.y)
			add_vertex(xf * local_p, xf.basis * local_n, Vector2(u * u_rep, t * v_rep), c, xf.basis * local_t, ao)

	var stride := segs + 1
	for j in n_prof - 1:
		for i in segs:
			var a := base + j * stride + i
			var b_i := a + 1
			var c_i := a + stride
			var d_i := c_i + 1
			var hint := _bucket().normals[a] + _bucket().normals[d_i]
			add_tri(a, b_i, d_i, hint)
			add_tri(a, d_i, c_i, hint)

	if cap_bot and (profile[0] as Vector2).x > 1e-4:
		var p0: Vector2 = profile[0]
		var n_dn := xf.basis * Vector3.DOWN
		var cc := add_vertex(xf * Vector3(0.0, p0.y, 0.0), n_dn, Vector2(0.5, 0.5), col.darkened(0.15), xf.basis * Vector3.RIGHT, ao_bot * 0.8)
		var ring0 := _bucket().verts.size()
		for i in segs:
			var ang := TAU * float(i) / segs
			var lp := Vector3(cos(ang) * p0.x * ellip.x, p0.y, sin(ang) * p0.x * ellip.y)
			add_vertex(xf * lp, n_dn, Vector2(0.5 + cos(ang) * 0.5, 0.5 + sin(ang) * 0.5), col.darkened(0.12), xf.basis * Vector3.RIGHT, ao_bot * 0.85)
		for i in segs:
			add_tri(cc, ring0 + i, ring0 + (i + 1) % segs, n_dn)

	if cap_top and (profile[n_prof - 1] as Vector2).x > 1e-4:
		var p1: Vector2 = profile[n_prof - 1]
		var n_up := xf.basis * Vector3.UP
		var off := Vector3(bend.x, 0.0, bend.y)
		var cc := add_vertex(xf * (Vector3(0.0, p1.y, 0.0) + off), n_up, Vector2(0.5, 0.5), top_col, xf.basis * Vector3.RIGHT, ao_top)
		var ring1 := _bucket().verts.size()
		for i in segs:
			var ang := TAU * float(i) / segs
			var lp := Vector3(cos(ang) * p1.x * ellip.x, p1.y, sin(ang) * p1.x * ellip.y) + off
			add_vertex(xf * lp, n_up, Vector2(0.5 + cos(ang) * 0.5, 0.5 + sin(ang) * 0.5), top_col, xf.basis * Vector3.RIGHT, ao_top)
		for i in segs:
			add_tri(cc, ring1 + i, ring1 + (i + 1) % segs, n_up)


# ---------------------------------------------------------------------------
# 2. Torus / partial arch
# ---------------------------------------------------------------------------

## Torus lying in the local XZ plane (axis = +Y). Supports partial arcs.
func torus(xf: Transform3D, major_r: float, minor_r: float, segs: int, tube_segs: int,
		col: Color, arc_start := 0.0, arc_end := TAU, squash := Vector3.ONE, cap_ends := true) -> void:
	var closed := absf((arc_end - arc_start) - TAU) < 0.01
	var base := _bucket().verts.size()
	for i in segs + 1:
		var u := float(i) / segs
		var a := lerpf(arc_start, arc_end, u)
		var ca := cos(a)
		var sa := sin(a)
		var center := Vector3(ca * major_r * squash.x, 0.0, sa * major_r * squash.z)
		var rad_dir := Vector3(ca, 0.0, sa)
		var tan_dir := Vector3(-sa * squash.x, 0.0, ca * squash.z).normalized()
		for j in tube_segs + 1:
			var v := float(j) / tube_segs
			var ph := TAU * float(j % tube_segs) / tube_segs
			var cp := cos(ph)
			var sp := sin(ph)
			var off := rad_dir * (cp * minor_r) + Vector3.UP * (sp * minor_r * squash.y)
			var n_loc := rad_dir * cp + Vector3.UP * (sp / maxf(squash.y, 0.1))
			var ao := lerpf(0.78, 1.0, sp * 0.5 + 0.5)
			add_vertex(xf * (center + off), xf.basis * n_loc, Vector2(u * 2.0, v), col, xf.basis * tan_dir, ao)
	var stride := tube_segs + 1
	for i in segs:
		for j in tube_segs:
			var a := base + i * stride + j
			var b_i := a + 1
			var c_i := a + stride
			var d_i := c_i + 1
			var hint := _bucket().normals[a] + _bucket().normals[d_i]
			add_tri(a, c_i, d_i, hint)
			add_tri(a, d_i, b_i, hint)
	if not closed and cap_ends:
		for end in 2:
			var a := arc_start if end == 0 else arc_end
			var ca := cos(a)
			var sa := sin(a)
			var center := Vector3(ca * major_r * squash.x, 0.0, sa * major_r * squash.z)
			var rad_dir := Vector3(ca, 0.0, sa)
			var tan_dir := Vector3(-sa * squash.x, 0.0, ca * squash.z).normalized() * (-1.0 if end == 0 else 1.0)
			var cc := add_vertex(xf * center, xf.basis * tan_dir, Vector2(0.5, 0.5), col, xf.basis * rad_dir, 0.9)
			var r0 := _bucket().verts.size()
			for j in tube_segs:
				var ph := TAU * float(j) / tube_segs
				var off := rad_dir * (cos(ph) * minor_r) + Vector3.UP * (sin(ph) * minor_r * squash.y)
				add_vertex(xf * (center + off), xf.basis * tan_dir, Vector2(0.5 + cos(ph) * 0.5, 0.5 + sin(ph) * 0.5), col, xf.basis * rad_dir, 0.9)
			for j in tube_segs:
				add_tri(cc, r0 + j, r0 + (j + 1) % tube_segs, xf.basis * tan_dir)


# ---------------------------------------------------------------------------
# 3. Bishop-frame swept tube along arbitrary 3D path
# ---------------------------------------------------------------------------

## Sweeps a smooth circular or oval tube along `pts` with per-point `radii`.
func tube_path(pts: PackedVector3Array, radii: PackedFloat32Array, tube_segs: int,
		col: Color, closed := false, cap_ends := true, aspect := 1.0) -> void:
	var n := pts.size()
	if n < 2 or tube_segs < 3:
		return
	var count := n + (1 if closed else 0)
	var tang := PackedVector3Array()
	tang.resize(count)
	for i in count:
		var p_prev := pts[(i - 1 + n) % n] if closed else pts[maxi(i - 1, 0)]
		var p_next := pts[(i + 1) % n] if closed else pts[mini(i + 1, n - 1)]
		var d := p_next - p_prev
		tang[i] = d.normalized() if d.length_squared() > 1e-12 else Vector3.UP

	# Parallel-transport (Bishop) frame avoids twisting flips.
	var fx := PackedVector3Array()
	var fy := PackedVector3Array()
	fx.resize(count)
	fy.resize(count)
	var ref := Vector3.UP if absf(tang[0].y) < 0.92 else Vector3.BACK
	var x0 := ref.cross(tang[0]).normalized()
	fx[0] = x0
	fy[0] = tang[0].cross(x0).normalized()
	for i in range(1, count):
		var t := tang[i]
		var prev_x := fx[i - 1]
		var nx := prev_x - t * prev_x.dot(t)
		if nx.length_squared() < 1e-8:
			var alt := Vector3.UP if absf(t.y) < 0.92 else Vector3.RIGHT
			nx = alt.cross(t)
		fx[i] = nx.normalized()
		fy[i] = t.cross(fx[i]).normalized()

	# Arc lengths for U coordinate.
	var arc := PackedFloat32Array()
	arc.resize(count)
	arc[0] = 0.0
	for i in range(1, count):
		arc[i] = arc[i - 1] + pts[i % n].distance_to(pts[(i - 1) % n])
	var total := maxf(arc[count - 1], 1e-5)

	var base := _bucket().verts.size()
	for i in count:
		var idx_p := i % n
		var p := pts[idx_p]
		var r: float = radii[mini(idx_p, radii.size() - 1)]
		var u := arc[i] / total
		for j in tube_segs + 1:
			var v := float(j) / tube_segs
			var ph := TAU * float(j % tube_segs) / tube_segs
			var cp := cos(ph)
			var sp := sin(ph)
			var n_dir := (fx[i] * cp + fy[i] * (sp / maxf(aspect, 0.1))).normalized()
			var pos := p + fx[i] * (cp * r) + fy[i] * (sp * r * aspect)
			add_vertex(pos, n_dir, Vector2(u * 2.0, v), col, tang[i], 0.96)

	var stride := tube_segs + 1
	for i in count - 1:
		for j in tube_segs:
			var a := base + i * stride + j
			var b_i := a + 1
			var c_i := a + stride
			var d_i := c_i + 1
			var hint := _bucket().normals[a] + _bucket().normals[d_i]
			add_tri(a, c_i, d_i, hint)
			add_tri(a, d_i, b_i, hint)

	if not closed and cap_ends:
		for end in 2:
			var i := 0 if end == 0 else n - 1
			var p := pts[i]
			var r: float = radii[mini(i, radii.size() - 1)]
			if r <= 1e-5:
				continue
			var cap_n := -tang[i] if end == 0 else tang[i]
			var cc := add_vertex(p, cap_n, Vector2(0.5, 0.5), col, fx[i], 0.92)
			var r0 := _bucket().verts.size()
			for j in tube_segs:
				var ph := TAU * float(j) / tube_segs
				var pos := p + fx[i] * (cos(ph) * r) + fy[i] * (sin(ph) * r * aspect)
				add_vertex(pos, cap_n, Vector2(0.5 + cos(ph) * 0.5, 0.5 + sin(ph) * 0.5), col, fx[i], 0.92)
			for j in tube_segs:
				add_tri(cc, r0 + j, r0 + (j + 1) % tube_segs, cap_n)


# ---------------------------------------------------------------------------
# 4. Beveled 3D strap / ribbon along arbitrary surface curve
# ---------------------------------------------------------------------------

## Sweeps a solid rectangular/beveled ribbon of width `widths[i]` and `thickness`
## along `pts`, facing outward along `out_normals[i]`.
func ribbon_path(pts: PackedVector3Array, out_normals: PackedVector3Array,
		widths: PackedFloat32Array, thickness: float, col: Color, closed := false) -> void:
	var n := pts.size()
	if n < 2:
		return
	var count := n + (1 if closed else 0)
	var half_t := thickness * 0.5
	# Build 4 corners per station: top-left, top-right, bot-right, bot-left
	var rings: Array = []
	var arc := PackedFloat32Array()
	arc.resize(count)
	arc[0] = 0.0
	for i in range(1, count):
		arc[i] = arc[i - 1] + pts[i % n].distance_to(pts[(i - 1) % n])
	var total := maxf(arc[count - 1], 1e-5)

	var side_dirs := PackedVector3Array()
	var tangs := PackedVector3Array()
	var norms := PackedVector3Array()
	side_dirs.resize(count)
	tangs.resize(count)
	norms.resize(count)
	for i in count:
		var idx := i % n
		var p_prev := pts[(i - 1 + n) % n] if closed else pts[maxi(i - 1, 0)]
		var p_next := pts[(i + 1) % n] if closed else pts[mini(i + 1, n - 1)]
		var t := (p_next - p_prev)
		t = t.normalized() if t.length_squared() > 1e-12 else Vector3.FORWARD
		var n_out := out_normals[mini(idx, out_normals.size() - 1)].normalized()
		var s := t.cross(n_out)
		if s.length_squared() < 1e-8:
			s = Vector3.UP.cross(t)
		s = s.normalized()
		n_out = s.cross(t).normalized()
		tangs[i] = t
		side_dirs[i] = s
		norms[i] = n_out
		var hw: float = widths[mini(idx, widths.size() - 1)] * 0.5
		var p := pts[idx]
		rings.append([
			p - s * hw + n_out * half_t,
			p + s * hw + n_out * half_t,
			p + s * hw - n_out * half_t,
			p - s * hw - n_out * half_t,
		])

	# 4 faces around perimeter: 0=outer(+n), 1=right(+s), 2=inner(-n), 3=left(-s)
	var face_pairs := [[0, 1], [1, 2], [2, 3], [3, 0]]
	for f in 4:
		var k0: int = face_pairs[f][0]
		var k1: int = face_pairs[f][1]
		var base := _bucket().verts.size()
		var ao := 1.0 if f == 0 else (0.86 if f == 1 or f == 3 else 0.70)
		var fc := col if f == 0 else (col.darkened(0.06) if f != 2 else col.darkened(0.14))
		for i in count:
			var u := arc[i] / total
			var fn: Vector3
			match f:
				0: fn = norms[i]
				1: fn = side_dirs[i]
				2: fn = -norms[i]
				_: fn = -side_dirs[i]
			add_vertex(rings[i][k0], fn, Vector2(u, 0.0), fc, tangs[i], ao)
			add_vertex(rings[i][k1], fn, Vector2(u, 1.0), fc, tangs[i], ao)
		for i in count - 1:
			var a := base + i * 2
			var b_i := a + 1
			var c_i := a + 2
			var d_i := a + 3
			var hint := _bucket().normals[a]
			add_quad(a, b_i, d_i, c_i, hint)

	if not closed:
		for end in 2:
			var i := 0 if end == 0 else n - 1
			var fn := -tangs[i] if end == 0 else tangs[i]
			var r: Array = rings[i]
			var i0 := add_vertex(r[0], fn, Vector2(0, 0), col.darkened(0.08), side_dirs[i], 0.85)
			var i1 := add_vertex(r[1], fn, Vector2(1, 0), col.darkened(0.08), side_dirs[i], 0.85)
			var i2 := add_vertex(r[2], fn, Vector2(1, 1), col.darkened(0.08), side_dirs[i], 0.85)
			var i3 := add_vertex(r[3], fn, Vector2(0, 1), col.darkened(0.08), side_dirs[i], 0.85)
			add_quad(i0, i1, i2, i3, fn)


# ---------------------------------------------------------------------------
# 5. Rounded / chamfered box
# ---------------------------------------------------------------------------

## Soft beveled box centred at xf.origin.
func rounded_box(xf: Transform3D, size: Vector3, bevel: float, col: Color, segs := 2) -> void:
	var h := size * 0.5
	var r := clampf(bevel, 0.001, minf(h.x, minf(h.y, h.z)) * 0.85)
	var inner := h - Vector3.ONE * r
	# Sample the straight edges as well as the rounded corners. Every face
	# uses the same edge samples, with a separate UV island for the fabric.
	var steps := maxi(segs, 1)
	var stride := 2 * (steps + 1)
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		var tangent := Vector3.ZERO
		tangent[u] = 1.0
		for side: float in [-1.0, 1.0]:
			var base := _bucket().verts.size()
			var q := Vector3.ZERO
			q[axis] = side * h[axis]
			for j in stride:
				q[v] = _bevel_coord(j, steps, h[v], r)
				for i in stride:
					q[u] = _bevel_coord(i, steps, h[u], r)
					var core := q.clamp(-inner, inner)
					var n := (q - core).normalized()
					var pos := core + n * r
					var uv := Vector2(pos[u] / size[u], pos[v] / size[v]) + Vector2.ONE * 0.5
					add_vertex(xf * pos, xf.basis * n, uv, col, xf.basis * tangent.slide(n).normalized(), 0.9 + 0.1 * n.y)
					if i > 0 and j > 0:
						var k := base + j * stride + i
						var hint := xf.basis * n
						add_tri(k - stride - 1, k - stride, k, hint)
						add_tri(k - stride - 1, k, k - 1, hint)


func _bevel_coord(i: int, steps: int, extent: float, radius: float) -> float:
	if i <= steps:
		return -extent + radius * float(i) / steps
	return extent - radius * float(steps * 2 + 1 - i) / steps


# ---------------------------------------------------------------------------
# 6. Smooth ellipsoid / pom-pom / pearl
# ---------------------------------------------------------------------------

func ellipsoid(xf: Transform3D, radii: Vector3, col: Color, rings := 10, segs := 16,
		lump := 0.0, seed := 0.0, ao_bot := 0.80, top_col := Color(0, 0, 0, 0)) -> void:
	var base := _bucket().verts.size()
	var tc := top_col if top_col.a > 0.0 else col
	for j in rings + 1:
		var v := float(j) / rings
		var phi := PI * v
		var sp := sin(phi)
		var cp := cos(phi)
		for i in segs + 1:
			var u := float(i) / segs
			var th := TAU * float(i % segs) / segs
			var d := Vector3(sp * cos(th), cp, sp * sin(th))
			var k := 1.0
			if lump > 0.0:
				var key := Vector3(i % segs if j != 0 and j != rings else 0, j, seed)
				k += lump * (_hash3(key) - 0.5) * 2.0
			var p := Vector3(d.x * radii.x, d.y * radii.y, d.z * radii.z) * k
			var n_loc := Vector3(d.x / maxf(radii.x, 1e-4), d.y / maxf(radii.y, 1e-4), d.z / maxf(radii.z, 1e-4))
			var t_loc := Vector3(-sin(th) * radii.x, 0.0, cos(th) * radii.z)
			var c := col.lerp(tc, clampf(d.y * 0.5 + 0.5, 0.0, 1.0))
			var ao := lerpf(ao_bot, 1.0, clampf(d.y * 0.5 + 0.6, 0.0, 1.0))
			add_vertex(xf * p, xf.basis * n_loc, Vector2(u, v), c, xf.basis * t_loc, ao)
	var stride := segs + 1
	for j in rings:
		for i in segs:
			var a := base + j * stride + i
			var b_i := a + 1
			var c_i := a + stride
			var d_i := c_i + 1
			var hint := _bucket().normals[a] + _bucket().normals[d_i]
			if j != 0:
				add_tri(a, b_i, d_i, hint)
			if j != rings - 1:
				add_tri(a, d_i, c_i, hint)


# ---------------------------------------------------------------------------
# 7. Faceted cut gemstone
# ---------------------------------------------------------------------------

## Flat-faceted cut jewel pointing along local +Y (table top, girdle, pavilion).
func gem(xf: Transform3D, r: float, h: float, facets: int, col: Color) -> void:
	var n := maxi(facets, 5)
	var r_top := r * 0.58
	var y_top := h * 0.55
	var y_mid := h * 0.12
	var y_bot := -h * 0.45
	var top_c := xf * Vector3(0.0, y_top, 0.0)
	var bot_c := xf * Vector3(0.0, y_bot, 0.0)
	var top_ring: Array[Vector3] = []
	var mid_ring: Array[Vector3] = []
	for i in n:
		var a := TAU * float(i) / n
		top_ring.append(xf * Vector3(cos(a) * r_top, y_top, sin(a) * r_top))
		mid_ring.append(xf * Vector3(cos(a) * r, y_mid, sin(a) * r))
	var n_up := (xf.basis * Vector3.UP).normalized()
	for i in n:
		var j := (i + 1) % n
		# Top table facet
		var t0 := add_vertex(top_c, n_up, Vector2(0.5, 0.5), col.lightened(0.18), xf.basis * Vector3.RIGHT, 1.0)
		var t1 := add_vertex(top_ring[i], n_up, Vector2(0.0, 0.0), col.lightened(0.12), xf.basis * Vector3.RIGHT, 1.0)
		var t2 := add_vertex(top_ring[j], n_up, Vector2(1.0, 0.0), col.lightened(0.12), xf.basis * Vector3.RIGHT, 1.0)
		add_tri(t0, t1, t2, n_up)
		# Crown bezel facet (flat shaded!)
		var fn := (top_ring[j] - top_ring[i]).cross(mid_ring[i] - top_ring[i])
		var out_hint := ((top_ring[i] + mid_ring[j]) * 0.5 - xf.origin).normalized()
		if fn.dot(out_hint) < 0.0:
			fn = -fn
		fn = fn.normalized()
		var tan_v := (top_ring[j] - top_ring[i]).normalized()
		var c0 := add_vertex(top_ring[i], fn, Vector2(0, 1), col.lightened(0.08), tan_v, 1.0)
		var c1 := add_vertex(top_ring[j], fn, Vector2(1, 1), col.lightened(0.08), tan_v, 1.0)
		var c2 := add_vertex(mid_ring[j], fn, Vector2(1, 0), col, tan_v, 0.96)
		var c3 := add_vertex(mid_ring[i], fn, Vector2(0, 0), col, tan_v, 0.96)
		add_quad(c0, c1, c2, c3, fn)
		# Pavilion facet
		var pn := (mid_ring[j] - mid_ring[i]).cross(bot_c - mid_ring[i])
		var p_hint := ((mid_ring[i] + mid_ring[j]) * 0.5 - xf.origin - n_up * h * 0.5).normalized()
		if pn.dot(p_hint) < 0.0:
			pn = -pn
		pn = pn.normalized()
		var p0 := add_vertex(mid_ring[i], pn, Vector2(0, 1), col.darkened(0.12), tan_v, 0.85)
		var p1 := add_vertex(mid_ring[j], pn, Vector2(1, 1), col.darkened(0.12), tan_v, 0.85)
		var p2 := add_vertex(bot_c, pn, Vector2(0.5, 0), col.darkened(0.22), tan_v, 0.75)
		add_tri(p0, p1, p2, pn)


# ---------------------------------------------------------------------------
# 8. Sculpted curved sheet / wing / cape / tulle / lens grid
# ---------------------------------------------------------------------------

## Builds a curved grid (Array of rows; each row is PackedVector3Array of same length).
## Row index -> v (0..1), column index -> u (0..1).
## If `thickness > 0`, generates solid front + back surfaces + perimeter walls.
## Otherwise generates a single surface (or double-sided opaque pair if `double_sided` and not translucent).
func wing_sheet(grid: Array, col: Color, edge_col := Color(0, 0, 0, 0),
		double_sided := true, thickness := 0.0, ao_root := 0.88, back_col := Color(0, 0, 0, 0)) -> void:
	var rows := grid.size()
	if rows < 2:
		return
	var cols := (grid[0] as PackedVector3Array).size()
	if cols < 2:
		return
	var ec := edge_col if edge_col.a > 0.0 else col
	var bc := back_col if back_col.a > 0.0 else col.darkened(0.08)

	# Compute smooth per-vertex normals and tangents from grid neighbours.
	var nrm: Array = []
	var tan: Array = []
	for r in rows:
		var nr := PackedVector3Array()
		var tr := PackedVector3Array()
		nr.resize(cols)
		tr.resize(cols)
		for c in cols:
			var p_l: Vector3 = (grid[r] as PackedVector3Array)[maxi(c - 1, 0)]
			var p_r: Vector3 = (grid[r] as PackedVector3Array)[mini(c + 1, cols - 1)]
			var p_u: Vector3 = (grid[maxi(r - 1, 0)] as PackedVector3Array)[c]
			var p_d: Vector3 = (grid[mini(r + 1, rows - 1)] as PackedVector3Array)[c]
			var du := p_r - p_l
			var dv := p_d - p_u
			var fn := du.cross(dv)
			if fn.length_squared() < 1e-16:
				fn = Vector3.UP
			else:
				fn = fn.normalized()
			nr[c] = fn
			tr[c] = du.normalized() if du.length_squared() > 1e-12 else Vector3.RIGHT
		nrm.append(nr)
		tan.append(tr)

	var half_t := thickness * 0.5
	var base_f := _bucket().verts.size()
	for r in rows:
		var v := float(r) / (rows - 1)
		for c in cols:
			var u := float(c) / (cols - 1)
			var p: Vector3 = (grid[r] as PackedVector3Array)[c]
			var fn: Vector3 = (nrm[r] as PackedVector3Array)[c]
			var ft: Vector3 = (tan[r] as PackedVector3Array)[c]
			var cc := col.lerp(ec, smoothstep(0.5, 1.0, maxf(u, v)))
			var ao := lerpf(ao_root, 1.0, clampf(v * 0.6 + 0.4, 0.0, 1.0))
			add_vertex(p + fn * half_t, fn, Vector2(u, v), cc, ft, ao)
	for r in rows - 1:
		for c in cols - 1:
			var a := base_f + r * cols + c
			var b_i := a + 1
			var c_i := a + cols
			var d_i := c_i + 1
			var hint: Vector3 = (nrm[r] as PackedVector3Array)[c]
			add_quad(a, b_i, d_i, c_i, hint)

	var need_back := thickness > 0.0001 or (double_sided and not _translucent)
	if need_back:
		var base_b := _bucket().verts.size()
		for r in rows:
			var v := float(r) / (rows - 1)
			for c in cols:
				var u := float(c) / (cols - 1)
				var p: Vector3 = (grid[r] as PackedVector3Array)[c]
				var fn: Vector3 = (nrm[r] as PackedVector3Array)[c]
				var ft: Vector3 = (tan[r] as PackedVector3Array)[c]
				var cc := bc.lerp(ec, smoothstep(0.6, 1.0, maxf(u, v)))
				add_vertex(p - fn * half_t, -fn, Vector2(u, v), cc, -ft, ao_root * 0.88)
		for r in rows - 1:
			for c in cols - 1:
				var a := base_b + r * cols + c
				var b_i := a + 1
				var c_i := a + cols
				var d_i := c_i + 1
				var hint: Vector3 = -(nrm[r] as PackedVector3Array)[c]
				add_quad(a, c_i, d_i, b_i, hint)

		# Stitch perimeter edge walls when thickened.
		if thickness > 0.0001:
			var stitch := func(idx_f0: int, idx_f1: int, idx_b0: int, idx_b1: int) -> void:
				var bk := _bucket()
				var p0 := bk.verts[idx_f0]
				var p1 := bk.verts[idx_f1]
				var p2 := bk.verts[idx_b1]
				var p3 := bk.verts[idx_b0]
				var en := (p1 - p0).cross(p3 - p0)
				if en.length_squared() < 1e-16:
					return
				en = en.normalized()
				var et := (p1 - p0).normalized()
				var w0 := add_vertex(p0, en, Vector2(0, 0), ec, et, 0.9)
				var w1 := add_vertex(p1, en, Vector2(1, 0), ec, et, 0.9)
				var w2 := add_vertex(p2, en, Vector2(1, 1), ec, et, 0.85)
				var w3 := add_vertex(p3, en, Vector2(0, 1), ec, et, 0.85)
				add_quad(w0, w1, w2, w3, en)
			for c in cols - 1:
				stitch.call(base_f + c, base_f + c + 1, base_b + c, base_b + c + 1)
				var lr := (rows - 1) * cols
				stitch.call(base_f + lr + c + 1, base_f + lr + c, base_b + lr + c + 1, base_b + lr + c)
			for r in rows - 1:
				stitch.call(base_f + (r + 1) * cols, base_f + r * cols, base_b + (r + 1) * cols, base_b + r * cols)
				stitch.call(base_f + r * cols + cols - 1, base_f + (r + 1) * cols + cols - 1,
					base_b + r * cols + cols - 1, base_b + (r + 1) * cols + cols - 1)


# ---------------------------------------------------------------------------
# 9. Sculpted 3D multi-petal flower blossom
# ---------------------------------------------------------------------------

## 3D cupped flower blossom centered at xf.origin, facing local +Y.
func petal_flower(xf: Transform3D, r: float, petals: int, petal_col: Color,
		center_col: Color, leaf_col: Color) -> void:
	var n := maxi(petals, 4)
	var saved_mat := int(_mat_id)
	var saved_pat := int(_pat_id)
	var saved_sc := _scale
	var saved_sec := _sec_col
	var saved_glow := _glow
	var saved_pm := _pat_metal
	var saved_tr := _translucent

	# Cupped satin petals.
	set_style(Mat.SATIN_SILK, Pat.NONE, 6.0, petal_col.lightened(0.25))
	for k in n:
		var ang := TAU * float(k) / n
		var b_p := Basis(Vector3.UP, ang) * Basis(Vector3.RIGHT, 0.28)
		var p_xf := xf * Transform3D(b_p, Vector3(cos(ang) * r * 0.48, r * 0.08, sin(ang) * r * 0.48))
		ellipsoid(p_xf, Vector3(r * 0.50, r * 0.14, r * 0.34), petal_col, 5, 10, 0.0, 0.0, 0.82, petal_col.lightened(0.22))

	# Golden pearlescent stamen center.
	set_style(Mat.GEM_PEARL, Pat.NONE, 6.0, center_col, 0.15)
	ellipsoid(xf * Transform3D(Basis.IDENTITY, Vector3(0.0, r * 0.14, 0.0)), Vector3(r * 0.26, r * 0.18, r * 0.26), center_col, 5, 10, 0.0, 0.0, 0.9)

	# 2 tiny sculpted leaves peeking out underneath.
	if leaf_col.a > 0.01:
		set_style(Mat.CLOTH, Pat.NONE, 8.0, leaf_col.lightened(0.15))
		for k in 2:
			var ang := 0.6 + k * PI * 0.95
			var b_l := Basis(Vector3.UP, ang) * Basis(Vector3.RIGHT, -0.18)
			var l_xf := xf * Transform3D(b_l, Vector3(cos(ang) * r * 0.65, -r * 0.05, sin(ang) * r * 0.65))
			ellipsoid(l_xf, Vector3(r * 0.42, r * 0.07, r * 0.22), leaf_col, 4, 8)

	set_style(saved_mat, saved_pat, saved_sc, saved_sec, saved_glow, saved_pm, saved_tr)


# ---------------------------------------------------------------------------
# 10. Faceted 3D star
# ---------------------------------------------------------------------------

## Faceted 3D star lying in local XY plane (depth along Z).
func star3d(xf: Transform3D, outer_r: float, inner_r: float, depth: float, points: int, col: Color) -> void:
	var n := maxi(points, 4) * 2
	var ring: Array[Vector3] = []
	for i in n:
		var a := TAU * float(i) / n + PI * 0.5
		var rr := outer_r if (i % 2 == 0) else inner_r
		ring.append(xf * Vector3(cos(a) * rr, sin(a) * rr, 0.0))
	var f_tip := xf * Vector3(0.0, 0.0, depth * 0.5)
	var b_tip := xf * Vector3(0.0, 0.0, -depth * 0.5)
	var z_f := (xf.basis * Vector3.BACK).normalized()
	for side in 2:
		var tip := f_tip if side == 0 else b_tip
		var hint_z := z_f if side == 0 else -z_f
		for i in n:
			var j := (i + 1) % n
			var fn := (ring[i] - tip).cross(ring[j] - tip)
			if fn.dot(hint_z) < 0.0:
				fn = -fn
			fn = fn.normalized()
			var tan_v := (ring[j] - ring[i]).normalized()
			var c_tip := col.lightened(0.15) if side == 0 else col
			var v0 := add_vertex(tip, fn, Vector2(0.5, 1.0), c_tip, tan_v, 1.0)
			var v1 := add_vertex(ring[i], fn, Vector2(0.0, 0.0), col, tan_v, 0.92)
			var v2 := add_vertex(ring[j], fn, Vector2(1.0, 0.0), col, tan_v, 0.92)
			add_tri(v0, v1, v2, fn)


# ---------------------------------------------------------------------------
# Commit into ArrayMesh
# ---------------------------------------------------------------------------

func commit(mesh: ArrayMesh = null, skinned := false) -> ArrayMesh:
	var m := mesh if mesh else ArrayMesh.new()
	_commit_bucket(m, _opaque, opaque_material(), skinned)
	_commit_bucket(m, _trans, translucent_material(), skinned)
	return m


func _commit_bucket(m: ArrayMesh, b: _Bucket, mat: Material, skinned: bool) -> void:
	if b.is_empty():
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = b.verts
	arr[Mesh.ARRAY_NORMAL] = b.normals
	arr[Mesh.ARRAY_TANGENT] = b.tangents
	arr[Mesh.ARRAY_TEX_UV] = b.uvs
	arr[Mesh.ARRAY_COLOR] = b.colors
	arr[Mesh.ARRAY_CUSTOM0] = b.c0
	arr[Mesh.ARRAY_CUSTOM1] = b.c1
	arr[Mesh.ARRAY_INDEX] = b.indices
	if skinned and b.bi.size() == b.verts.size() * 4:
		arr[Mesh.ARRAY_BONES] = b.bi
		arr[Mesh.ARRAY_WEIGHTS] = b.bw
	var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
	m.surface_set_material(m.get_surface_count() - 1, mat)

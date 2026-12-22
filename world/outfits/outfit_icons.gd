class_name OutfitIcons
extends Node
## Real pictures of the outfit items, for the wardrobe grid and the "new outfit"
## toast. Each item's actual 3D mesh (the very one she wears) is posed in a small
## off-screen photo studio, sixteen to a sheet, rendered once and kept for the
## rest of the session. Soft garments (sweater, cape, tutu...) are shot in the
## shape they take on a kitten, and the special coats are shot on a little copy
## of her own kitten wearing them.
##
##   var tex := OutfitIcons.icon(id)   # Texture2D, or null while it is still being made
##   OutfitIcons.version               # goes up whenever new pictures arrive (redraw then)
##
## Until a picture is ready, and wherever nothing is rendered at all (headless
## tests), callers draw their simple 2D stand-in instead.

const CELL := 192
const COLS := 4
const ROWS := 4
## How much of its square an item fills.
const FILL := 0.90
## Soft garments that only exist in the shape of a kitten (see OutfitBuilder).
const SOFT := OutfitBuilder.SKINNED_SHAPES
## Mesh building allowed per frame before the rest waits for the next one.
const BUDGET_USEC := 5000

const UNPREMULTIPLY := """
shader_type canvas_item;
render_mode blend_disabled;
// The 3D studio renders onto a transparent background, so its edge and glass
// pixels come out premultiplied; turn them back into plain colour + alpha.
// Gossamer wings, tulle and lenses are also made a bit more solid, or they
// would all but vanish against the coloured cards.
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = c.a > 0.002 ? vec4(min(c.rgb / c.a, vec3(1.0)), pow(c.a, 0.74)) : vec4(0.0);
}
"""

## New pictures fade in over this long (seconds).
const FADE := 0.18
## The studio frees its render targets after this long with nothing to do.
const IDLE_FREE := 4.0

static var version := 0
## Timings, for tools/icon_sheet.gd.
static var stats := {"sheets": 0, "build_ms": 0.0, "readback_ms": 0.0, "kitten_ms": 0.0}
static var _icons: Dictionary = {}
## id -> Time.get_ticks_msec() when its picture arrived (for the fade-in).
static var _born: Dictionary = {}
static var _last_born := -100000
static var _queue: Array[String] = []
static var _studio: OutfitIcons
static var _coats_for := ""
static var _blank_sheets := 0

var _vp: SubViewport
var _flat: SubViewport
var _stage: Node3D
var _kitten: Kitten
var _kitten_for := ""
var _busy := false
var _idle := 0.0


## The picture of item `id`, or null while it is being made (it is queued).
static func icon(id: String) -> Texture2D:
	if id.begins_with("coat_"):
		_check_coats()
	var t: Texture2D = _icons.get(id)
	if t == null and enabled() and not _icons.has(id) and not _queue.has(id):
		t = UiPictures.take("outfit_" + id)
		if t:
			_icons[id] = t
			return t
	if t == null:
		request(id, true)
	return t


## 0..1 while a new picture fades in, then 1.
static func fade(id: String) -> float:
	return clampf((Time.get_ticks_msec() - int(_born.get(id, 0))) / (FADE * 1000.0), 0.0, 1.0)


## True while some picture is still fading in (keep redrawing).
static func fading() -> bool:
	return Time.get_ticks_msec() - _last_born < int(FADE * 1000.0) + 20


## Queues a picture. `soon` moves it to the front (cards on screen right now).
static func request(id: String, soon := false) -> void:
	if id == "" or _icons.has(id) or not enabled():
		return
	if not _queue.has(id) and UiPictures.has("outfit_" + id):
		return   # (icon() gets it from there the moment it is shown.)
	var at := _queue.find(id)
	if at >= 0:
		if soon and at > 0:
			_queue.remove_at(at)
			_queue.push_front(id)
		return
	if OutfitCatalog.get_item(id).is_empty():
		return
	if soon:
		_queue.push_front(id)
	else:
		_queue.append(id)
	if not is_instance_valid(_studio):
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null or tree.root == null:
			return
		_studio = OutfitIcons.new()
		tree.root.add_child.call_deferred(_studio)


## False where nothing is ever drawn (headless runs), or if a device keeps
## handing back blank pictures (then everyone uses the 2D stand-ins).
static func enabled() -> bool:
	return _blank_sheets < 3 and DisplayServer.get_name() != "headless"


## Coat pictures show her own kitten: re-shoot them when she changes breed.
static func _check_coats() -> void:
	var key := _breed_key()
	if key == _coats_for:
		return
	_coats_for = key
	for id: String in _icons.keys():
		if id.begins_with("coat_"):
			_icons.erase(id)


static func _breed_key() -> String:
	return "%s|%d" % [Game.player_breed, Game.custom_breed.hash()]


func _ready() -> void:
	name = "OutfitIconStudio"
	process_mode = Node.PROCESS_MODE_ALWAYS
	var px := Vector2i(CELL * COLS, CELL * ROWS)
	_vp = SubViewport.new()
	_vp.size = px
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_build_set()
	# A second, 2D pass straightens the alpha so the pictures draw cleanly anywhere.
	_flat = SubViewport.new()
	_flat.size = px
	_flat.transparent_bg = true
	_flat.disable_3d = true
	_flat.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_flat)
	var rect := TextureRect.new()
	rect.texture = _vp.get_texture()
	rect.size = Vector2(px)
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sh := Shader.new()
	sh.code = UNPREMULTIPLY
	var sm := ShaderMaterial.new()
	sm.shader = sh
	rect.material = sm
	_flat.add_child(rect)


func _build_set() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	# A soft studio sky, only for lighting and for metal and gems to reflect.
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.62, 0.74, 0.98)
	sky_mat.sky_horizon_color = Color(0.98, 0.94, 0.96)
	sky_mat.ground_horizon_color = Color(0.96, 0.90, 0.86)
	sky_mat.ground_bottom_color = Color(0.55, 0.48, 0.50)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.54
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.07
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)

	# Key light from the upper left, a cool fill from the right, a rim from behind.
	var lights := [[Vector3(-40, -38, 0), 1.05, Color(1.0, 0.97, 0.92)],
		[Vector3(-15, 60, 0), 0.24, Color(0.82, 0.88, 1.0)],
		[Vector3(-28, 138, 0), 0.79, Color(1.0, 0.95, 0.98)]]
	for l in lights:
		var dl := DirectionalLight3D.new()
		dl.rotation_degrees = l[0]
		dl.light_energy = l[1]
		dl.light_color = l[2]
		_vp.add_child(dl)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(ROWS)
	cam.position = Vector3(0.0, 0.0, 20.0)
	cam.near = 1.0
	cam.far = 40.0
	cam.current = true
	_vp.add_child(cam)

	_stage = Node3D.new()
	_vp.add_child(_stage)


func _process(delta: float) -> void:
	if _busy:
		return
	if not _queue.is_empty():
		_idle = 0.0
		_shoot()
		return
	# Nothing left to photograph: free the render targets (the pictures stay).
	_idle += delta
	if _idle > IDLE_FREE:
		if _studio == self:
			_studio = null
		queue_free()


## Photographs the next sheet of up to 16 queued items (at most one coat, since
## there is one kitten to model them).
func _shoot() -> void:
	_busy = true
	var batch: Array[String] = []
	var has_coat := false
	var needs_kitten := false
	var i := 0
	while i < _queue.size() and batch.size() < COLS * ROWS:
		var it := OutfitCatalog.get_item(_queue[i])
		var coat := int(it.slot) == OutfitCatalog.Slot.COAT
		if coat and has_coat:
			i += 1
			continue
		has_coat = has_coat or coat
		needs_kitten = needs_kitten or coat or str(it.shape) in SOFT
		batch.append(_queue[i])
		_queue.remove_at(i)

	if needs_kitten and (_kitten == null or _kitten_for != _breed_key()):
		var tk := Time.get_ticks_usec()
		_make_kitten()
		stats.kitten_ms = (Time.get_ticks_usec() - tk) / 1000.0
		# Let her settle into her pose, then stop animating: she holds it.
		await get_tree().process_frame
		await get_tree().process_frame
		_kitten.process_mode = Node.PROCESS_MODE_DISABLED
	if _kitten:
		_kitten.visible = false

	# Building the meshes is the slow part, so only do a few milliseconds of it
	# per frame: the game keeps running smoothly while the pictures are made.
	var t0 := Time.get_ticks_usec()
	for k in batch.size():
		var tb := Time.get_ticks_usec()
		_place(OutfitCatalog.get_item(batch[k]), k)
		stats.build_ms += (Time.get_ticks_usec() - tb) / 1000.0
		if Time.get_ticks_usec() - t0 > BUDGET_USEC and k < batch.size() - 1:
			await get_tree().process_frame
			t0 = Time.get_ticks_usec()
	if has_coat:
		await get_tree().process_frame

	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_flat.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var tr := Time.get_ticks_usec()
	var img := _flat.get_texture().get_image()
	stats.readback_ms += (Time.get_ticks_usec() - tr) / 1000.0
	stats.sheets += 1
	for c in _stage.get_children():
		c.queue_free()
	if _kitten:
		_kitten.visible = false
	if img == null or img.is_empty() or img.get_used_rect().size == Vector2i.ZERO:
		_blank_sheets += 1
		_busy = false
		return
	# Keep only the squares in use (a coat on its own is one square, not 16).
	var n := batch.size()
	if n < COLS * ROWS:
		img = img.get_region(Rect2i(0, 0, mini(n, COLS) * CELL, ceili(float(n) / COLS) * CELL))
	for k in n:
		if not batch[k].begins_with("coat_"):
			UiPictures.made("outfit_" + batch[k], img.get_region(Rect2i(Vector2i((k % COLS) * CELL, (k / COLS) * CELL), Vector2i(CELL, CELL))))
	img.fix_alpha_edges()
	img.generate_mipmaps()
	var sheet := ImageTexture.create_from_image(img)
	var now := Time.get_ticks_msec()
	for k in n:
		var at := AtlasTexture.new()
		at.atlas = sheet
		at.region = Rect2(Vector2((k % COLS) * CELL, (k / COLS) * CELL), Vector2(CELL, CELL))
		at.filter_clip = true
		_icons[batch[k]] = at
		_born[batch[k]] = now
	_last_born = now
	version += 1
	_busy = false


func _make_kitten() -> void:
	if _kitten:
		_kitten.queue_free()
	_kitten = Kitten.new()
	_kitten.breed = Game.load_player_breed()
	_kitten.alive = false
	_kitten.anim = Kitten.Anim.SIT
	_kitten.visible = false
	_kitten_for = _breed_key()
	_vp.add_child(_kitten)


## Centre of sheet square `k` in studio units (each square is 1 x 1).
func _cell_center(k: int) -> Vector3:
	return Vector3(float(k % COLS) - COLS * 0.5 + 0.5, ROWS * 0.5 - 0.5 - float(k / COLS), 0.0)


func _place(item: Dictionary, k: int) -> void:
	var c := _cell_center(k)
	var view := view_for(item)
	var turn := Basis(Vector3.RIGHT, view.y) * Basis(Vector3.UP, view.x)
	if int(item.slot) == OutfitCatalog.Slot.COAT:
		_pose_kitten(item, c, turn)
		return
	var mesh: Mesh
	if str(item.shape) in SOFT and _kitten:
		mesh = OutfitBuilder.garment_mesh(item, _kitten, true)
	else:
		mesh = OutfitBuilder.make_mesh(item, {"icon": true}, false)
	if mesh == null or mesh.get_surface_count() == 0:
		return
	var box := _bounds(mesh, turn)
	var s := FILL / maxf(maxf(box.size.x, box.size.y), 1e-4)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = Transform3D(turn.scaled(Vector3.ONE * s), c - box.get_center() * s)
	_stage.add_child(mi)


func _pose_kitten(item: Dictionary, c: Vector3, turn: Basis) -> void:
	if _kitten == null:
		return
	var b := _kitten.get_breed()
	b.skin = int(item.get("skin", 0))
	_kitten.refresh_materials()
	_kitten.visible = true
	# Sitting, she is about as tall as the top of her head and ears.
	var rh := float(_kitten.info.get("head_radius", 0.08)) * b.size
	var h := _kitten.get_head_height() + rh * 1.55
	var s := FILL / maxf(h, 1e-4)
	var mid := Vector3(0.0, h * 0.5, rh * 0.4)
	_kitten.transform = Transform3D(turn.scaled(Vector3.ONE * s), c - (turn * mid) * s)


## Measure the entire silhouette after rotation. Tiny details like the pumpkin
## stem can otherwise land outside their square and appear in a neighbour.
static func _bounds(mesh: Mesh, turn: Basis) -> AABB:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for s in mesh.get_surface_count():
		var verts: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		for vertex in verts:
			var p: Vector3 = turn * vertex
			lo = lo.min(p)
			hi = hi.max(p)
	if lo.x > hi.x:
		return AABB()
	return AABB(lo, hi - lo)


## (yaw, pitch) each kind of item is photographed from: a three-quarter view
## from a little above, from behind for things worn on her back.
static func view_for(item: Dictionary) -> Vector2:
	var shape := str(item.get("shape", ""))
	match int(item.get("slot", 0)):
		OutfitCatalog.Slot.HAT:
			return Vector2(-0.40, 0.54 if shape == "beret" else 0.26)
		OutfitCatalog.Slot.PAWS:
			return Vector2(-0.52, 0.42)
		OutfitCatalog.Slot.MOUTH:
			# Nearly face-on: mouth items are held sideways, with their candy,
			# bloom or star facing forward.
			return Vector2(-0.25, 0.12)
		OutfitCatalog.Slot.FACE:
			return Vector2(-0.28, 0.10)
		OutfitCatalog.Slot.NECK:
			if shape in SOFT:
				# Scarf and bandana from the front, so the knot and tails show.
				return Vector2(-0.45, 0.20)
			return Vector2(-0.35, 0.55)
		OutfitCatalog.Slot.BACK:
			match shape:
				"backpack":
					return Vector2(-0.75, 0.81)
				"jetpack":
					# From behind and to one side: rockets, bells and flames.
					return Vector2(-2.30, 0.45)
				"cape":
					return Vector2(PI + 0.35, 0.55)
				"pumpkin_cape":
					# From behind and above, so the jack-o'-lantern face shows.
					return Vector2(PI + 0.30, 0.75)
				"sweater", "hoodie", "sundress":
					# From her side, so it reads as a little coat along her body.
					return Vector2(-1.09, 0.35)
				"shark_fin":
					# From her side, so the fin shows its swept-back shape.
					return Vector2(-1.45, 0.25)
				"rainbow_cloud":
					return Vector2(-0.28, 0.16)
				"easter_basket":
					return Vector2(-0.70, 0.45)
				"tutu":
					# Looking at the frilly ring, as if from behind her.
					return Vector2(PI + 0.45, 0.40)
				"shell":
					return Vector2(-2.20, 0.45)
			# Wings: from behind, as she shows them off.
			return Vector2(PI + 0.25, 0.10)
	return Vector2(-0.55, 0.12)

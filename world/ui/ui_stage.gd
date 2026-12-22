class_name UiStage
extends Control
## A little 3D stage inside a menu: a real trophy, medal, outfit piece or course
## diorama turning under studio lights, with nothing behind it.
##
##   var st := UiStage.make("trophy")            # a live one, for a hero spot
##   var tex := UiStage.shot("fish")             # a still picture, for small icons
##                                               # (null until it's ready; then
##                                               # UiStage.version goes up)
##
## Props: fish, yarn, star, trophy, crown, medal1-3, outfit:<item id>,
## ride:<sea friend>:<skin>, cat:<breed> (a portrait, stills only; my_cat() is hers),
## course:<course id> (also course:whisker_cup), class:<school class>[:<step>].
## Where nothing is rendered (headless tests) both simply stay empty and callers
## draw their 2D stand-in.

## Seconds per turn of the turntable; 0 = it only sways.
var turn_time := 9.0
var sway := 0.0
## Follows the finger / mouse a little, so it feels solid.
var parallax := 0.16
var kind := ""
var view := Vector2(0.0, 0.16)   # yaw, pitch of the camera side
var _vp: SubViewport
var _cam: Camera3D
var _piv: Node3D
var _friend: SeaFriendModel
var _tilt := Vector2.ZERO
var _t := 0.0
var _pic: TextureRect


## Little scenes sway in front of the camera; single props turn right round.
static func _is_scene(what: String) -> bool:
	return what.begins_with("course:") or what.begins_with("class:")


static func enabled() -> bool:
	return DisplayServer.get_name() != "headless"


static func make(what: String) -> UiStage:
	var s := UiStage.new()
	s.kind = what
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _is_scene(what):
		s.turn_time = 0.0
		s.sway = 0.34 if what.begins_with("course:") else 0.24
		s.view = Vector2(0.0, 0.48 if what.ends_with("color_dash") else 0.36)
	elif what.begins_with("outfit:"):
		s.turn_time = 0.0
		s.sway = 0.75
	elif what.begins_with("medal"):
		s.turn_time = 0.0
		s.sway = 0.55
		s.view = Vector2(0.0, 0.08)
	return s


func _ready() -> void:
	if not enabled():
		return
	_vp = new_studio()
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)
	_piv = Node3D.new()
	_vp.add_child(_piv)
	var prop := build_prop(kind, true)
	_piv.add_child(prop)
	if kind.begins_with("ride:"):
		_friend = prop.get_child(0) as SeaFriendModel
		_friend.rotation.y = -0.98
		_friend.position = -(_friend.basis * _bounds(_friend).get_center())
	_cam = Camera3D.new()
	_cam.fov = 26.0
	_cam.near = 0.05
	_cam.far = 200.0
	_vp.add_child(_cam)
	_pic = TextureRect.new()
	_pic.texture = _vp.get_texture()
	_pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# The viewport's picture is premultiplied by its alpha.
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_pic.material = cm
	add_child(_pic)
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	if _vp == null or size.x < 4.0 or size.y < 4.0:
		return
	# Sharp on a 2560 px tablet without drawing more than the menu shows.
	var sc := clampf(get_window().get_screen_transform().get_scale().x, 1.0, 1.7) if is_inside_tree() else 1.0
	_vp.size = Vector2i((size * sc).clampf(16.0, 900.0))
	_frame()


func _frame() -> void:
	if _friend:
		# The porthole is circular. A rotated bounding box includes a lot of
		# empty space next to a long tail, so frame the model in local space.
		var diameter := _bounds(_friend).get_longest_axis_size()
		_cam.position = Vector3(0, sin(view.y), cos(view.y)) * diameter * 2.83
		_cam.look_at(Vector3.ZERO)
		return
	var keep := _piv.rotation
	_piv.rotation = Vector3.ZERO
	var yaws: Array = []
	if turn_time > 0.0:
		for k in 12:
			yaws.append(TAU * float(k) / 12.0)
	else:
		yaws = [-sway, -sway * 0.5, 0.0, sway * 0.5, sway]
	frame_camera(_cam, _bounds(_piv), view, size.x / maxf(size.y, 1.0), yaws, 0.84 if _is_scene(kind) else 1.02)
	_piv.rotation = keep


## Puts the camera as close as it can be with the whole prop in the picture, at
## every turn in `yaws` (the prop turns about the vertical axis through its origin).
static func frame_camera(cam: Camera3D, box: AABB, at: Vector2, aspect: float, yaws: Array, margin: float) -> void:
	var dir := Vector3(sin(at.x) * cos(at.y), sin(at.y), cos(at.x) * cos(at.y))
	var right := Vector3.UP.cross(dir).normalized()
	var up := dir.cross(right)
	var half := tan(deg_to_rad(cam.fov * 0.5))
	var pts := PackedVector3Array()
	for y: float in yaws:
		for i in 8:
			pts.append(box.get_endpoint(i).rotated(Vector3.UP, y))
	# Centre of the picture first, then how far back it has to stand.
	var mid := Vector3(0.0, box.get_center().y, 0.0)
	var d := 0.1
	for _pass in 4:
		var lo := Vector2.INF
		var hi := -Vector2.INF
		d = 0.1
		for p in pts:
			var q := p - mid
			d = maxf(d, maxf(absf(q.dot(right)) / (half * aspect), absf(q.dot(up)) / half) * margin + q.dot(dir))
		for p in pts:
			var q := p - mid
			var z := maxf(d - q.dot(dir), 0.05)
			var s := Vector2(q.dot(right), q.dot(up)) / z
			lo = lo.min(s)
			hi = hi.max(s)
		mid += (right * (lo.x + hi.x) + up * (lo.y + hi.y)) * 0.5 * d
	cam.position = mid + dir * d
	cam.basis = Basis(right, up, dir)


func _process(delta: float) -> void:
	if _piv == null or not is_visible_in_tree():
		return
	_t += delta
	var yaw := TAU * _t / turn_time if turn_time > 0.0 else sin(_t * 0.9) * sway
	var m := get_global_mouse_position()
	var want := ((m - (global_position + size * 0.5)) / get_viewport_rect().size).limit_length(0.6)
	_tilt = _tilt.lerp(want, 1.0 - exp(-delta * 5.0))
	if _friend:
		_friend.stroke(_t * 4.0)
	_piv.rotation = Vector3(_tilt.y * parallax * 2.0, yaw + _tilt.x * parallax * 3.0, 0.0)


# ---------------------------------------------------------------------------
# The studio and its props
# ---------------------------------------------------------------------------

## An empty off-screen studio: soft sky to reflect, a warm key, a cool fill and a
## rim light from behind.
static func new_studio() -> SubViewport:
	var vp := SubViewport.new()
	# Posed by hand each frame: physics interpolation would lag behind.
	vp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.size = Vector2i(256, 256)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.70, 0.78, 1.0)
	sky_mat.sky_horizon_color = Color(1.0, 0.95, 0.95)
	sky_mat.ground_horizon_color = Color(1.0, 0.90, 0.84)
	sky_mat.ground_bottom_color = Color(0.62, 0.50, 0.56)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.57
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.10
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var lights := [[Vector3(-42, -38, 0), 1.06, Color(1.0, 0.96, 0.90)],
		[Vector3(-15, 62, 0), 0.25, Color(0.80, 0.86, 1.0)],
		[Vector3(-28, 146, 0), 0.84, Color(1.0, 0.94, 0.98)]]
	for l in lights:
		var dl := DirectionalLight3D.new()
		dl.rotation_degrees = l[0]
		dl.light_energy = l[1]
		dl.light_color = l[2]
		vp.add_child(dl)
	return vp


static func _her_breed() -> KittenBreed:
	var p := (Engine.get_main_loop() as SceneTree).get_first_node_in_group("player") as KittenPlayer
	return p.breed if p and p.breed else load("res://kittens/breeds/ginger_tabby.tres") as KittenBreed


## The portrait of her own cat as it looks now (a new one after she changes it).
static func my_cat() -> String:
	return "cat:me:%d" % hash(_her_breed().to_dict())


## Cats that aren't loaded: a saved game's (key -> its custom look or breed path).
static var _looks: Dictionary = {}


## The portrait of a cat from its look: a KittenBreed.to_dict(), or a breed's path
## (a saved game's cat on the title menu).
static func cat_look(look: Variant) -> String:
	var key := "cat:look:%d" % hash(look)
	_looks[key] = look
	return key


static func build_prop(what: String, live := false) -> Node3D:
	if what.begins_with("course:"):
		var d := RaceDiorama.new()
		d.course_id = what.substr(7)
		d.with_kitten = live
		return d
	if what.begins_with("class:"):
		var part := what.split(":")
		var sd := SchoolDiorama.new()
		sd.class_id = part[1]
		sd.step = int(part[2]) if part.size() > 2 else -1
		return sd
	if what.begins_with("outfit:"):
		return _outfit(what.substr(7))
	if what.begins_with("cat:"):
		var root := Node3D.new()
		var k := Kitten.new()
		if what.begins_with("cat:me:"):
			k.breed = _her_breed()
		elif what.begins_with("cat:look:"):
			var look: Variant = _looks.get(what, "")
			if look is Dictionary:
				k.breed = KittenBreed.from_dict(look)
			elif ResourceLoader.exists(str(look)):
				k.breed = load(str(look)) as KittenBreed
			else:
				k.breed = load(Game.DEFAULT_BREED) as KittenBreed
		else:
			k.breed = load(KittenBreed.path_of(what.substr(4))) as KittenBreed
		k.alive = false
		k.fur_quality = 1
		k.anim = Kitten.Anim.SIT
		root.add_child(k)
		return root
	if what.begins_with("ride:"):
		var part := what.split(":")
		return _ride(part[1], part[2] if part.size() > 2 else Game.selected_ride_skin)
	if what.begins_with("critter:"):
		# A hidden critter, a little turned so its face and side both show.
		var root := Node3D.new()
		var id := what.substr(8)
		var m := CritterModels.build(id)
		CritterKit.fluff_up(m)
		# Show the ducklings, trailing ants and the near side of curled tails.
		m.rotation.y = -0.52 if id in ["duck", "ant", "red_squirrel", "house_mouse", "red_panda", "merkitten", "gummy_worm", "sugar_glider", "bookworm"] else 0.5
		root.add_child(m)
		return root
	if what.begins_with("medal"):
		return Text3D.medal(int(what.substr(5)))
	match what:
		"trophy":
			return Text3D.trophy()
		"crown":
			return Text3D.crown()
		"star":
			return _star()
		"yarn":
			return _yarn()
		_:
			return _fish()


## Three-quarter portraits show both eyes and the sweep of the tail.
static func _ride(kind: String, skin: String) -> Node3D:
	var root := Node3D.new()
	var m := SeaFriendModel.new(kind, skin, Dolphin.SKIN_PALETTES.get(skin, []))
	m.rotation.y = -0.68
	root.add_child(m)
	return root


static func _outfit(id: String) -> Node3D:
	var root := Node3D.new()
	var item := OutfitCatalog.get_item(id)
	if item.is_empty():
		return root
	var mesh: Mesh = OutfitBuilder.make_mesh(item, {"icon": true}, false)
	if mesh == null or mesh.get_surface_count() == 0:
		return root
	var v := OutfitIcons.view_for(item)
	var b := Basis(Vector3.RIGHT, v.y) * Basis(Vector3.UP, v.x)
	var box := OutfitIcons._bounds(mesh, b)
	var s := 1.0 / maxf(maxf(box.size.x, box.size.y), 1e-4)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = Transform3D(b.scaled(Vector3.ONE * s), -box.get_center() * s)
	root.add_child(mi)
	return root


static func _gold(mk: MeshKit, root: Node3D) -> void:
	var mi := mk.make_instance(root, "Gold", false)
	mi.material_override = Text3D.gold_material()


static func _toy(mk: MeshKit, root: Node3D) -> void:
	var mi := mk.make_instance(root, "Toy", false)
	mi.material_override = RaceCourses.toy_material()


## The fish coin as a chubby golden toy, swimming to the left.
static func _fish() -> Node3D:
	var root := Node3D.new()
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var gold := Color(1.0, 0.76, 0.20)
	var deep := Color(1.0, 0.52, 0.12)
	mk.sphere(Transform3D(Basis.from_scale(Vector3(1.0, 0.76, 0.52)), Vector3.ZERO), 1.0, gold, 18, 28, 0.0, 0.0, 1.0, deep)
	for sy: float in [-1.0, 1.0]:
		mk.sphere(Transform3D(Basis(Vector3.BACK, sy * 0.72) * Basis.from_scale(Vector3(0.62, 0.30, 0.16)), Vector3(1.30, sy * 0.36, 0)), 1.0, deep, 12, 18, 0.0, 0.0, 1.0, deep.darkened(0.12))
	mk.sphere(Transform3D(Basis(Vector3.BACK, -0.35) * Basis.from_scale(Vector3(0.48, 0.30, 0.12)), Vector3(0.10, 0.80, 0)), 1.0, deep, 10, 16)
	mk.sphere(Transform3D(Basis(Vector3.BACK, 0.5) * Basis.from_scale(Vector3(0.34, 0.18, 0.10)), Vector3(0.18, -0.12, 0.52)), 1.0, deep, 10, 16)
	_gold(mk, root)
	var f := MeshKit.new()
	f.jitter = 0.0
	f.sphere(Transform3D(Basis.IDENTITY, Vector3(-0.52, 0.18, 0.40)), 0.17, Color.WHITE, 10, 14)
	f.sphere(Transform3D(Basis.IDENTITY, Vector3(-0.56, 0.18, 0.51)), 0.105, Color(0.16, 0.10, 0.20), 8, 12)
	f.sphere(Transform3D(Basis.IDENTITY, Vector3(-0.60, 0.23, 0.60)), 0.035, Color.WHITE, 5, 8)
	f.sphere(Transform3D(Basis.from_scale(Vector3(1, 0.6, 0.5)), Vector3(-0.42, -0.12, 0.46)), 0.12, Color(1.0, 0.46, 0.46), 8, 12)
	_toy(f, root)
	root.rotation = Vector3(0.10, 0.42, 0.06)
	var holder := Node3D.new()
	holder.add_child(root)
	return holder


static func _yarn() -> Node3D:
	var root := Node3D.new()
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var gold := Color(1.0, 0.74, 0.18)
	var lit := Color(1.0, 0.88, 0.44)
	mk.sphere(Transform3D.IDENTITY, 0.94, gold.darkened(0.22), 14, 22)
	# Strands wound round it in three directions.
	for w in 3:
		var b := Basis(Vector3(0.3 + w, 0.8, 0.2 * w).normalized(), 0.5 + 1.15 * w)
		for k in 6:
			var u := (float(k) - 2.5) / 2.5 * 0.62
			var r := sqrt(maxf(0.0, 1.0 - u * u)) * 0.97
			var last := Vector3(r, u, 0)
			for i in range(1, 23):
				var a := TAU * float(i) / 22.0
				var p := Vector3(cos(a) * r, u, sin(a) * r)
				mk.cylinder(Transform3D(b * BuiltLandmark.basis_y(p - last), b * last), 0.095, 0.095, last.distance_to(p) * 1.06, 6, lit if (k + w) % 2 == 0 else gold, false)
				last = p
	var tail := Vector3(0.60, -0.80, 0.30)
	for i in range(1, 9):
		var u := float(i) / 8.0
		var p := Vector3(0.60 + u * 0.95, -0.80 - sin(u * PI) * 0.16 + u * 0.05, 0.30 + sin(u * 5.0) * 0.14)
		mk.cylinder(Transform3D(BuiltLandmark.basis_y(p - tail), tail), 0.09, 0.09, tail.distance_to(p) * 1.1, 7, lit, false)
		tail = p
	mk.sphere(Transform3D(Basis.IDENTITY, tail), 0.11, lit, 6, 8)
	_gold(mk, root)
	return root


static func _star() -> Node3D:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	# Puffed up: each point is a fat tube from the middle, over a round belly.
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var gold := Color(1.0, 0.78, 0.20)
	var flat := Basis.from_scale(Vector3(1, 1, 0.62))
	for i in 5:
		var a := PI * 0.5 + TAU * float(i) / 5.0
		var d := Vector3(cos(a), sin(a), 0)
		mk.cylinder(Transform3D(flat * BuiltLandmark.basis_y(d), Vector3.ZERO), 0.53, 0.19, 0.80, 24, gold, false)
		mk.sphere(Transform3D(flat, d * 0.78), 0.205, gold.lightened(0.12), 10, 18)
	mk.sphere(Transform3D(flat, Vector3.ZERO), 0.56, gold, 14, 24)
	mi.mesh = mk.commit()
	mi.material_override = Text3D.gold_material()
	root.add_child(mi)
	return root


static func _in_kitten(n: Node, root: Node) -> bool:
	while n != null and n != root:
		if n is Kitten:
			return true
		n = n.get_parent()
	return false


static func _bounds(root: Node3D) -> AABB:
	var sd := root.get_child(0) as SchoolDiorama if root.get_child_count() > 0 else null
	if sd and sd.frame_box.size != Vector3.ZERO:
		return sd.frame_box
	var out := AABB()
	var first := true
	var inv := root.global_transform.affine_inverse()
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		# (A kitten's own boxes allow for every pose; she fits inside her diorama.)
		if mi.mesh == null or not mi.is_visible_in_tree() or _in_kitten(mi, root):
			continue
		var b := (inv * mi.global_transform) * mi.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out if not first else AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))


# ---------------------------------------------------------------------------
# Still pictures
# ---------------------------------------------------------------------------

## Goes up whenever a new picture is ready (redraw then).
static var version := 0
static var _shots: Dictionary = {}
static var _queue: Array[String] = []
## The one in front of the camera now. (Taking it twice would free the first
## picture while menus are still showing it.)
static var _taking := ""
static var _photo: _Photographer


## A still picture of a prop, or null while it is being taken (it's queued).
static func shot(what: String) -> Texture2D:
	var t: Texture2D = _shots.get(what)
	if t == null and enabled() and not _shots.has(what) and _taking != what:
		if not _queue.has(what):
			t = UiPictures.take("shot_" + what)
			if t:
				_shots[what] = t
				return t
		if not _queue.has(what):
			_queue.append(what)
		if not is_instance_valid(_photo):
			var tree := Engine.get_main_loop() as SceneTree
			if tree and tree.root:
				_photo = _Photographer.new()
				tree.root.add_child.call_deferred(_photo)
	return t


class _Photographer extends Node:
	const PX := 224
	const FLAT := """
shader_type canvas_item;
render_mode blend_disabled;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = c.a > 0.002 ? vec4(min(c.rgb / c.a, vec3(1.0)), c.a) : vec4(0.0);
}
"""
	var _vp: SubViewport
	var _flat: SubViewport
	var _cam: Camera3D
	var _busy := false
	var _idle := 0.0

	func _ready() -> void:
		name = "UiStagePhotographer"
		process_mode = Node.PROCESS_MODE_ALWAYS
		_vp = UiStage.new_studio()
		_vp.size = Vector2i(PX, PX)
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_vp)
		_cam = Camera3D.new()
		_cam.fov = 24.0
		_cam.near = 0.05
		_cam.far = 200.0
		_vp.add_child(_cam)
		_flat = SubViewport.new()
		_flat.size = Vector2i(PX, PX)
		_flat.transparent_bg = true
		_flat.disable_3d = true
		_flat.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_flat)
		var rect := TextureRect.new()
		rect.texture = _vp.get_texture()
		rect.size = Vector2(PX, PX)
		var sh := Shader.new()
		sh.code = FLAT
		var sm := ShaderMaterial.new()
		sm.shader = sh
		rect.material = sm
		_flat.add_child(rect)

	func _exit_tree() -> void:
		UiStage._taking = ""

	func _process(delta: float) -> void:
		if _busy:
			return
		if UiStage._queue.is_empty():
			_idle += delta
			if _idle > 4.0:
				if UiStage._photo == self:
					UiStage._photo = null
				queue_free()
			return
		_idle = 0.0
		_take(UiStage._queue.pop_front())

	func _take(what: String) -> void:
		_busy = true
		UiStage._taking = what
		var piv := Node3D.new()
		_vp.add_child(piv)
		piv.add_child(UiStage.build_prop(what))
		await get_tree().process_frame
		var box := UiStage._bounds(piv)
		var pitch := 0.40 if what.begins_with("course:") or what == "class:color_dash:1" else (0.06 if what.begins_with("medal") or what == "star" else 0.20)
		if what.begins_with("cat:"):
			# Let her settle into her pose, then a close-up of her face.
			for _f in 3:
				await get_tree().process_frame
			var k := piv.get_child(0).get_child(0) as Kitten
			var rh := float(k.info.get("head_radius", 0.08)) * k.get_breed().size
			# (A Kittycorn's horn and hair want to be in the picture too.)
			var more := 1.0 if k.info.has("horn_tip") else 0.0
			var at := Vector3(rh * 0.1 * more, k.get_head_height() + rh * (0.22 + 0.28 * more), rh * 0.8)
			_cam.position = at + Vector3(0.28, 0.06, 1.0).normalized() * rh * (8.4 + 1.7 * more)
			_cam.look_at(at)
		else:
			if what.begins_with("class:"):
				# Give the kittens a moment to get into their poses.
				await get_tree().create_timer(0.45).timeout
			UiStage.frame_camera(_cam, box, Vector2(0.0, pitch), 1.0, [0.0], 1.04)
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		_flat.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var img := _flat.get_texture().get_image()
		piv.queue_free()
		if img and not img.is_empty() and img.get_used_rect().size != Vector2i.ZERO:
			# Trim to the prop (kept square), so every icon fills its space.
			var used := img.get_used_rect()
			var side := mini(maxi(used.size.x, used.size.y) + 4, PX)
			var at := (used.get_center() - Vector2i(side, side) / 2).clamp(Vector2i.ZERO, Vector2i(PX - side, PX - side))
			img = img.get_region(Rect2i(at, Vector2i(side, side)))
			if what.begins_with("cat:"):
				# A portrait: her chest fades out instead of ending in a hard line.
				for y in range(int(side * 0.74), side):
					var k := 1.0 - smoothstep(side * 0.74, side * 0.97, float(y))
					for x in side:
						var p := img.get_pixel(x, y)
						p.a *= k
						img.set_pixel(x, y, p)
			img.fix_alpha_edges()
			img.generate_mipmaps()
			UiStage._shots[what] = ImageTexture.create_from_image(img)
			if not what.begins_with("cat:me") and not what.begins_with("cat:look"):
				UiPictures.made("shot_" + what, img)
		else:
			# This device hands back blanks: callers keep their 2D drawing.
			UiStage._shots[what] = null
		UiStage.version += 1
		UiStage._taking = ""
		_busy = false

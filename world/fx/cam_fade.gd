class_name CamFade
extends Node
## Keeps the view clear: whatever the camera is about to fly through (a checkpoint's
## flags, a door frame, a bouncing beach ball) melts away as it comes close, instead
## of flashing across the whole screen.
##
##   var f := CamFade.new()
##   arena.add_child(f)
##   f.watch(course_root)
##
## The hub and the islands have one as well (`watch_world`). There it waits until the
## camera nearly touches a thing (a climbing step, a slide, a lamp), and what she runs
## and climbs on counts too.
##
## Only a thing that is close gets a see-through copy of its material, and only while
## it is; everything else keeps its solid one. Ground is left alone: give a mesh the
## meta "ground" (or keep it flat) if she can stand on it.

## Solid from here on out, gone by NEAR (metres from the camera to its box).
const FAR := 3.9
const NEAR := 1.1

var far := FAR
var near := NEAR
var _close: Array = []   # the few worth looking at every frame
var _next := 0
var _round := 0
var _items: Array = []   # [MeshInstance3D, AABB, reach, see-through material, own override, level, shadow twin, close by]

static var _shaders: Dictionary = {}
static var _warmed: Dictionary = {}
static var _recipes: Dictionary = {}


func _ready() -> void:
	# After everything has moved, the camera last of all.
	process_priority = 850
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## Looks after every upright mesh under `root` (call again after adding more).
func watch(root: Node) -> void:
	_start()
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not _suits(mi) or mi.has_meta("ground"):
			continue
		var s := mi.global_transform.basis.get_scale().abs()
		if not _is_floor(mi.global_transform.basis, mi.mesh.get_aabb().size * s):
			_add(mi)
	_prewarm()


## The hub or an island: everything of a handy size, but not what belongs to a place of
## its own (`skip`: the islands out at sea, the player).
func watch_world(root: Node, skip: Callable = Callable()) -> void:
	far = 1.4
	near = 0.5
	_start()
	_round += 1
	var mine := _round
	var until := 0
	var todo: Array = [root]
	while not todo.is_empty():
		# (A little each frame: she may be playing already.)
		if Time.get_ticks_usec() > until:
			await get_tree().process_frame
			if not is_inside_tree() or mine != _round:
				return
			until = Time.get_ticks_usec() + 1000
		var what: Variant = todo.pop_back()
		if not is_instance_valid(what):
			continue
		var n := what as Node
		if not n.is_inside_tree() or n is Kitten or n is KittenPlayer or n is Camera3D or (skip.is_valid() and skip.call(n)):
			continue
		todo.append_array(n.get_children(true))
		var mi := n as MeshInstance3D
		if mi == null or not _suits(mi) or mi.mesh is TextMesh:
			continue
		var size := (mi.mesh.get_aabb().size * mi.global_transform.basis.get_scale().abs())
		var mid := size.x + size.y + size.z - size[size.max_axis_index()] - size[size.min_axis_index()]
		# (Tiny things can't fill the view; the camera keeps clear of the big ones.)
		if size.length() > 0.9 and mid > 0.12 and mid < 6.0 and size.length() < 16.0:
			_add(mi)
	_prewarm(true)


func _start() -> void:
	_restore()
	_items.clear()
	_close.clear()


func _suits(mi: MeshInstance3D) -> bool:
	if mi.mesh == null or mi.skin != null or mi.mesh.get_surface_count() != 1:
		return false
	var m := _material(mi)
	return not _see_through(m) and m != MeshKit.shy_material() and m != MeshKit.foliage_material() \
			and mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func _add(mi: MeshInstance3D) -> void:
	var box := mi.mesh.get_aabb()
	var s := mi.global_transform.basis.get_scale().abs()
	_items.append([mi, box, (box.size * s).length() * 0.5 + (box.get_center() * s).length() + far, null, null, 1.0, null, false])


## Something to walk on (much wider than it is high), or a whole skyful of things in one
## mesh? Those stay solid; so does what is too small to ever fill the view.
static func _is_floor(b: Basis, size: Vector3) -> bool:
	var up := 0
	for k in 3:
		if absf(b[k].normalized().y) > absf(b[up].normalized().y):
			up = k
	var high := size[up]
	var wide := maxf(size[(up + 1) % 3], size[(up + 2) % 3])
	var deep := minf(size[(up + 1) % 3], size[(up + 2) % 3])
	return high < deep * 0.5 or deep > 14.0 or maxf(high, deep) < 0.8 and wide < 2.5


func _exit_tree() -> void:
	_restore()


static func _material(mi: MeshInstance3D) -> Material:
	return mi.material_override if mi.material_override else mi.mesh.surface_get_material(0)


static func _see_through(m: Material) -> bool:
	if m is BaseMaterial3D:
		return (m as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	if m is ShaderMaterial:
		var code := (m as ShaderMaterial).shader.code
		return "ALPHA" in code or "CAM_FADE" in code
	return m == null


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	# Most of it is far away: go through that a part at a time.
	for _k in mini(_items.size(), maxi(40, _items.size() / 8)):
		_next = (_next + 1) % _items.size()
		var it: Array = _items[_next]
		if not it[7] and is_instance_valid(it[0]) and (it[0] as Node3D).is_inside_tree() \
				and eye.distance_to((it[0] as Node3D).global_position) < float(it[2]) + 4.0:
			it[7] = true
			_close.append(it)
	for i in range(_close.size() - 1, -1, -1):
		var it: Array = _close[i]
		if not is_instance_valid(it[0]):
			_close.remove_at(i)
			continue
		# An island can hold a detached mesh for reuse between visits.
		var mi: MeshInstance3D = it[0]
		if not mi.is_inside_tree():
			continue
		if it[5] == 1.0 and eye.distance_to(mi.global_position) > float(it[2]) + 5.0:
			it[7] = false
			_close.remove_at(i)
			continue
		var reach: float = it[2]
		var level := 1.0
		if eye.distance_squared_to(mi.global_position) < reach * reach:
			var xf := mi.global_transform
			var local := xf.affine_inverse() * eye
			var box: AABB = it[1]
			level = smoothstep(near, far, eye.distance_to(xf * local.clamp(box.position, box.end)))
		if level == it[5]:
			continue
		it[5] = level
		if level >= 0.999:
			it[5] = 1.0
			if it[3] != null and mi.material_override == it[3]:
				_solid(it)
			continue
		if mi.material_override != it[3] or it[3] == null:
			it[4] = mi.material_override
			if it[3] == null:
				it[3] = faded(_material(mi))
			elif it[3] is ShaderMaterial and it[4] == null and _material(mi) is ShaderMaterial:
				# (It may have got dark since.)
				(it[3] as ShaderMaterial).set_shader_parameter("night_amount", (_material(mi) as ShaderMaterial).get_shader_parameter("night_amount"))
			mi.material_override = it[3]
			if it[6] == null and mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
				it[6] = _twin(mi, it[4])
			if it[6]:
				(it[6] as MeshInstance3D).visible = true
		if it[3] is ShaderMaterial:
			(it[3] as ShaderMaterial).set_shader_parameter("cam_fade", level)
		else:
			(it[3] as BaseMaterial3D).albedo_color.a = level


func _solid(it: Array) -> void:
	(it[0] as MeshInstance3D).material_override = it[4]
	if it[6] and is_instance_valid(it[6]):
		(it[6] as MeshInstance3D).visible = false


## See-through things cast no shadow, so a solid twin that is nothing but shadow stands
## in for it (or the shadow would blink off the moment the fade begins).
func _twin(mi: MeshInstance3D, mat: Material) -> MeshInstance3D:
	var t := MeshInstance3D.new()
	t.name = "Shadow"
	t.mesh = mi.mesh
	t.material_override = mat
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mi.add_child(t)
	return t


func _restore() -> void:
	for it in _items:
		if is_instance_valid(it[0]) and it[3] != null and (it[0] as MeshInstance3D).material_override == it[3]:
			_solid(it)
		it[5] = 1.0


## A see-through copy of a solid material.
static func faded(m: Material) -> Material:
	if m is ShaderMaterial:
		var src := m as ShaderMaterial
		var out := ShaderMaterial.new()
		out.shader = _faded_shader(src.shader)
		for u in src.shader.get_shader_uniform_list():
			out.set_shader_parameter(u.name, src.get_shader_parameter(u.name))
		return out
	var b := m.duplicate() as BaseMaterial3D
	b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	b.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	return b


static func _faded_shader(sh: Shader) -> Shader:
	if _shaders.has(sh):
		return _shaders[sh]
	var code := sh.code
	var modes := code.find("render_mode ")
	if modes >= 0:
		code = code.insert(modes + 12, "depth_draw_always, ")
	else:
		code = code.insert(code.find(";") + 1, "\nrender_mode depth_draw_always;")
	# The world's own shader keeps its code in an include, which knows about this.
	var inc := code.find("#include")
	if inc >= 0:
		var kept := Shader.new()
		kept.code = code.insert(inc, "#define CAM_FADE
")
		_shaders[sh] = kept
		return kept
	var at := code.find("void fragment()")
	code = code.insert(at, "uniform float cam_fade = 1.0;\n")
	var i := code.find("{", at)
	var deep := 0
	while i < code.length():
		if code[i] == "{":
			deep += 1
		elif code[i] == "}":
			deep -= 1
			if deep == 0:
				break
		i += 1
	var out := Shader.new()
	out.code = code.insert(i, "\tALPHA = cam_fade;\n")
	_shaders[sh] = out
	return out


## Everything about a material that makes it need a shader of its own.
static func _recipe(m: Material) -> String:
	if m is ShaderMaterial:
		return str((m as ShaderMaterial).shader.get_instance_id())
	if _recipes.has(m.get_rid()):
		return _recipes[m.get_rid()]
	var s := ""
	for p in m.get_property_list():
		if int(p.usage) & PROPERTY_USAGE_STORAGE == 0:
			continue
		if p.type == TYPE_BOOL or p.type == TYPE_INT:
			s += str(int(m.get(p.name))) + ","
		elif p.type == TYPE_OBJECT:
			s += "T" if m.get(p.name) != null else "-"
	_recipes[m.get_rid()] = s
	return s


## Draws one speck with every see-through material this place can need, so the first
## real fade doesn't have to wait for its shader. `gently`: one a frame, for a place that
## is joining the game while she plays.
func _prewarm(gently := false) -> void:
	if DisplayServer.get_name() == "headless" or get_viewport().get_camera_3d() == null:
		return
	var todo: Array = []
	for it in _items:
		# (One that has started to fade meanwhile needs no warming.)
		if not is_instance_valid(it[0]) or it[3] != null:
			continue
		var m := _material(it[0])
		var mesh := (it[0] as MeshInstance3D).mesh
		var key := _recipe(m) + (str((mesh as ArrayMesh).surface_get_format(0)) if mesh is ArrayMesh else mesh.get_class())
		if not _warmed.has(key):
			# (Kept for good: with the last material of its kind the shader goes as well.)
			_warmed[key] = faded(m)
			todo.append([m, mesh, _warmed[key]])
	for t in todo:
		if gently:
			await get_tree().process_frame
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		if cam == null:
			return
		var f: Material = t[2]
		if f is ShaderMaterial:
			(f as ShaderMaterial).set_shader_parameter("cam_fade", 0.02)
		else:
			(f as BaseMaterial3D).albedo_color.a = 0.02
		var mi := MeshInstance3D.new()
		mi.mesh = t[1]
		mi.material_override = f
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3.ONE * 0.002
		mi.extra_cull_margin = 2.0
		# (Carried by the camera: she may be about to be moved to the start.)
		mi.position = Vector3(0, 0, -1.2)
		cam.add_child(mi)
		_twin(mi, t[0])
		get_tree().create_timer(0.9).timeout.connect(mi.queue_free)

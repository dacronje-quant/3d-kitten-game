class_name UiPuff
extends Node
## Turns the menus' flat vector icons into puffy 3D ones. An icon's own drawing
## code runs once into an off-screen sheet; a shader then rounds its edges, lights
## them, adds gloss, a thick side and a soft shadow, and the picture is kept.
##
##   if not UiPuff.draw(self, "gear", c, 46.0, func(ci, at, s): _draw_gear(ci, at, s)):
##       _draw_gear(self, c, 1.0)     # (still being made, or nothing renders here)
##
## `design` is how wide the drawing is in its own units when s = 1: it is drawn
## at (0, 0) and scaled to fill its square.

const CELL := 168
const GRID := 4
## Goes up whenever new pictures arrive (redraw then).
static var version := 0
static var _tex: Dictionary = {}
static var _jobs: Array = []        # [key, design, Callable]
static var _wanted: Dictionary = {}
static var _waiting: Array = []     # canvases to redraw when it's done
static var _studio: UiPuff

const SHADER := """
shader_type canvas_item;
render_mode blend_disabled;
uniform sampler2D src : filter_linear;
uniform vec2 px;
uniform float cell = 168.0;
float al(vec2 uv) { return texture(src, uv).a; }
void fragment() {
	vec2 uv = UV;
	vec4 t = texture(src, uv);
	// Which way is inside? Rounds the edges off like a pillow.
	vec2 g = vec2(0.0);
	float mass = 0.0;
	for (int i = 0; i < 20; i++) {
		float a = 6.2831853 * float(i) / 20.0;
		vec2 d = vec2(cos(a), sin(a));
		float a1 = al(uv + d * px * 2.6);
		float a2 = al(uv + d * px * 6.0);
		float a3 = al(uv + d * px * 10.0);
		g += d * (a1 * 0.9 + a2 * 1.0 + a3 * 0.7);
		mass += a1 + a2 + a3;
	}
	g /= 20.0;
	mass /= 60.0;
	vec3 n = normalize(vec3(-g * 1.56, 0.88));
	vec3 l = normalize(vec3(-0.42, -0.74, 0.62));
	float diff = dot(n, l);
	float spec = pow(max(dot(n, normalize(l + vec3(0.0, 0.0, 1.0))), 0.0), 33.0);
	vec3 col = t.a > 0.003 ? t.rgb / t.a : vec3(1.0);
	float cy = fract(uv.y / px.y / cell);
	vec3 shade = mix(vec3(0.50, 0.46, 0.74), vec3(1.0), clamp(0.50 + diff * 0.78, 0.0, 1.0));
	vec3 face = col * shade;
	face = mix(face, vec3(1.0), clamp(spec * 0.39 + max(0.0, diff - 0.80) * 0.7, 0.0, 0.8) * 0.9);
	// The crown reflects warm light, with a cooler rolled edge below.
	face *= mix(vec3(1.08, 1.04, 1.01), vec3(0.84, 0.86, 0.99), cy);
	face += vec3(0.05, 0.08, 0.12) * smoothstep(0.18, 0.62, n.y) * (1.0 - mass);
	// The thick side: the shape swept down.
	float side = 0.0;
	for (int k = 1; k <= 6; k++) {
		side = max(side, al(uv - vec2(0.0, float(k) * 1.1) * px));
	}
	float soft = 0.0;
	for (int i = 0; i < 14; i++) {
		float a = 6.2831853 * float(i) / 14.0;
		soft += al(uv - vec2(0.0, 9.0) * px + vec2(cos(a), sin(a)) * px * 5.0);
	}
	soft = soft / 14.0 * 0.21;
	vec3 side_col = mix(col * vec3(0.58, 0.51, 0.76), vec3(0.22, 0.18, 0.39), 0.42);
	float under_a = max(side * 0.80, soft);
	vec3 under = mix(vec3(0.10, 0.04, 0.24), side_col, clamp(side * 1.5, 0.0, 1.0));
	float a = t.a + under_a * (1.0 - t.a);
	COLOR = vec4(mix(under, face, t.a / max(a, 0.001)), a);
}
"""

var _vp: SubViewport
var _lit: SubViewport
var _sheet: Node2D
var _batch: Array = []
var _busy := false
var _idle := 0.0


## Draws icon `key` centred on `c`, `side` pixels across. False if its picture
## isn't ready (the flat drawing should be used; the canvas is redrawn later).
static func draw(canvas: CanvasItem, key: String, c: Vector2, side: float, design: float, art: Callable, alpha := 1.0) -> bool:
	var t: Texture2D = _tex.get(key)
	if t == null and not _tex.has(key) and not _wanted.has(key) and UiStage.enabled():
		t = UiPictures.take("puff_" + key)
		if t:
			_tex[key] = t
	if t == null:
		_request(key, design, art, canvas)
		return false
	# The sheet leaves a margin round each icon for its side and shadow.
	var s := side * float(CELL) / (float(CELL) - 44.0)
	canvas.draw_texture_rect(t, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, alpha))
	return true


static func _request(key: String, design: float, art: Callable, canvas: CanvasItem) -> void:
	if not UiStage.enabled() or _tex.has(key):
		return
	if canvas and not _waiting.has(canvas):
		_waiting.append(canvas)
	if _wanted.has(key):
		return
	_wanted[key] = true
	_jobs.append([key, design, art])
	if not is_instance_valid(_studio):
		var tree := Engine.get_main_loop() as SceneTree
		if tree and tree.root:
			_studio = UiPuff.new()
			tree.root.add_child.call_deferred(_studio)


func _ready() -> void:
	name = "UiPuffStudio"
	process_mode = Node.PROCESS_MODE_ALWAYS
	var px := CELL * GRID
	_vp = SubViewport.new()
	_vp.size = Vector2i(px, px)
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.msaa_2d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_sheet = Node2D.new()
	_sheet.draw.connect(_draw_sheet)
	_vp.add_child(_sheet)
	_lit = SubViewport.new()
	_lit.size = Vector2i(px, px)
	_lit.transparent_bg = true
	_lit.disable_3d = true
	_lit.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_lit)
	var r := ColorRect.new()
	r.size = Vector2(px, px)
	var sh := Shader.new()
	sh.code = SHADER
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("src", _vp.get_texture())
	sm.set_shader_parameter("px", Vector2.ONE / float(px))
	sm.set_shader_parameter("cell", float(CELL))
	r.material = sm
	_lit.add_child(r)


func _draw_sheet() -> void:
	for i in _batch.size():
		var job: Array = _batch[i]
		var at := Vector2(float(i % GRID) + 0.5, float(i / GRID) + 0.5) * CELL - Vector2(0, 6)
		var art: Callable = job[2]
		if art.is_valid():
			art.call(_sheet, at, (float(CELL) - 44.0) / float(job[1]))


func _process(delta: float) -> void:
	if _busy:
		return
	if _jobs.is_empty():
		_idle += delta
		if _idle > 3.0:
			if _studio == self:
				_studio = null
			queue_free()
		return
	_idle = 0.0
	_make()


func _make() -> void:
	_busy = true
	# One more frame, so everything asked for in this one goes on the same sheet.
	await get_tree().process_frame
	_batch = _jobs.slice(0, GRID * GRID)
	_jobs = _jobs.slice(GRID * GRID)
	_sheet.queue_redraw()
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_lit.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := _lit.get_texture().get_image()
	for i in _batch.size():
		var key: String = _batch[i][0]
		_tex[key] = null
		if img and not img.is_empty():
			var cellr := Rect2i(Vector2i(i % GRID, i / GRID) * CELL, Vector2i(CELL, CELL))
			var one := img.get_region(cellr)
			if one.get_used_rect().size != Vector2i.ZERO:
				one.fix_alpha_edges()
				one.generate_mipmaps()
				_tex[key] = ImageTexture.create_from_image(one)
				UiPictures.made("puff_" + key, one)
	_batch.clear()
	version += 1
	_busy = false
	var again := _waiting.duplicate()
	_waiting.clear()
	for c in again:
		if is_instance_valid(c):
			(c as CanvasItem).queue_redraw()

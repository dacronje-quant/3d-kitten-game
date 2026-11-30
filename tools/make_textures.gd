extends SceneTree
## Bakes the small tileable textures the shaders sample (run once, headless):
##   godot --headless --path . --script res://tools/make_textures.gd
## - world/props/detail_noise.png  RGB seamless painterly detail for MeshKit/terrain
##     R = soft large blotches, G = pebbly cells (stone/cracks), B = fine grain/fibre
## - world/ocean/water_normal.png  seamless ripple normal map for the sea
## - world/fx/soft_dot.png         round soft particle (droplets, pollen, snow, fireflies)
## - world/fx/sparkle.png          four-point twinkle star (magic, rewards, yarn)

const DETAIL := "res://world/props/detail_noise.png"
const WATER := "res://world/ocean/water_normal.png"
const DOT := "res://world/fx/soft_dot.png"
const SPARKLE := "res://world/fx/sparkle.png"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://world/fx"))
	_detail()
	_water()
	_dot()
	_sparkle()
	print("textures baked")
	quit()


func _noise(type: int, freq: float, octaves: int, seed_v: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.noise_type = type
	n.frequency = freq
	n.seed = seed_v
	n.fractal_type = FastNoiseLite.FRACTAL_FBM if octaves > 1 else FastNoiseLite.FRACTAL_NONE
	n.fractal_octaves = octaves
	return n


func _detail() -> void:
	var size := 512
	var blot := _noise(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.006, 3, 11).get_seamless_image(size, size, false, false, 0.1, true)
	var cell_n := _noise(FastNoiseLite.TYPE_CELLULAR, 0.022, 1, 23)
	cell_n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var cells := cell_n.get_seamless_image(size, size, false, false, 0.1, true)
	var grain := _noise(FastNoiseLite.TYPE_SIMPLEX, 0.09, 2, 37).get_seamless_image(size, size, false, false, 0.1, true)
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			img.set_pixel(x, y, Color(blot.get_pixel(x, y).r, cells.get_pixel(x, y).r, grain.get_pixel(x, y).r))
	img.save_png(DETAIL)


func _water() -> void:
	var size := 512
	var h := _noise(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.016, 3, 7).get_seamless_image(size, size, false, false, 0.1, true)
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var strength := 2.6
	for y in size:
		for x in size:
			var l := h.get_pixel((x - 1 + size) % size, y).r
			var r := h.get_pixel((x + 1) % size, y).r
			var u := h.get_pixel(x, (y - 1 + size) % size).r
			var d := h.get_pixel(x, (y + 1) % size).r
			var n := Vector3((l - r) * strength, (u - d) * strength, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	img.save_png(WATER)


func _dot() -> void:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / float(size) * 2.0 - Vector2.ONE
			var r := p.length()
			var core := 1.0 - smoothstep(0.0, 0.55, r)
			var halo := pow(maxf(0.0, 1.0 - r), 1.6)
			var a := clampf(maxf(core, halo * 0.85), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.save_png(DOT)


func _sparkle() -> void:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / float(size) * 2.0 - Vector2.ONE
			var r := p.length()
			# Four soft rays plus a round glowing core.
			var rays := maxf(_ray(p.x, p.y), _ray(p.y, p.x))
			var diag := maxf(_ray((p.x + p.y) * 0.7071, (p.x - p.y) * 0.7071), _ray((p.x - p.y) * 0.7071, (p.x + p.y) * 0.7071)) * 0.35
			var core := pow(maxf(0.0, 1.0 - r * 2.2), 1.5)
			var halo := pow(maxf(0.0, 1.0 - r), 3.0) * 0.5
			var a := clampf(maxf(maxf(rays, diag), maxf(core, halo)), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.save_png(SPARKLE)


## A ray along u, thinning toward its tip.
func _ray(u: float, v: float) -> float:
	var len_fade := maxf(0.0, 1.0 - absf(u))
	var width := 0.035 + 0.11 * len_fade * len_fade
	return pow(len_fade, 1.4) * (1.0 - smoothstep(0.0, width, absf(v)))

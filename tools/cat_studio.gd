extends SceneTree
## One cat from all sides and in all her poses, on one sheet, to see at a glance what is
## wrong with a new look (wear_sheet shows many clothes on one cat instead).
##
##   godot --path . --resolution 400x300 -s res://tools/cat_studio.gd -- --breed=kittycorn --shot=cat.png
##
## Options: --breed=kittycorn   any kittens/breeds/ or kittens/npc/ *.tres
##          --cells=face,run    which pictures (see CELLS; the default is a good first look)
##          --cells=all         every one of them
##          --outfit=crown_golden,scarf_cherry   what she wears
##          --looks=crown_golden,top_hat_midnight+scarf_cherry   one picture for each of these
##                              outfits, all of them of the first cell
##          --fur=1             the fur as on the tablet (2 = as on a PC, the default)
##
## The light in here is kind. In the game half of her is in the blue shade of the sky, so
## look at her colours there too.

const SIZE := Vector2i(560, 500)
const COLS := 4
const FIRST := "hero,face,faceL,side,back,top,walk,run,jump,fly,loaf,sleep"
## Pose, degrees round her, metres away, the height looked at, how far up the camera is.
const CELLS := {
	"hero": [Kitten.Anim.SIT, 18.0, 3.6, 0.72, 0.1], "face": [Kitten.Anim.SIT, 8.0, 2.1, 0.95, 0.05],
	"faceL": [Kitten.Anim.SIT, 48.0, 2.2, 0.9, 0.1], "happy": [Kitten.Anim.SIT, -20.0, 2.2, 0.92, 0.05],
	"top": [Kitten.Anim.SIT, 20.0, 2.6, 1.05, 0.7], "backsit": [Kitten.Anim.SIT, 160.0, 3.9, 0.7, 0.2],
	"idle": [Kitten.Anim.IDLE, 35.0, 3.8, 0.7, 0.12], "side": [Kitten.Anim.IDLE, 90.0, 3.9, 0.7, 0.1],
	"back": [Kitten.Anim.IDLE, 200.0, 3.9, 0.7, 0.25], "paws": [Kitten.Anim.IDLE, 25.0, 1.4, 0.18, 0.15],
	"far": [Kitten.Anim.IDLE, 35.0, 10.0, 0.7, 0.2], "walk": [Kitten.Anim.WALK, 50.0, 3.8, 0.7, 0.1],
	"run": [Kitten.Anim.RUN, 70.0, 3.9, 0.7, 0.1], "jump": [Kitten.Anim.JUMP, 60.0, 3.8, 0.7, 0.1],
	"fly": [Kitten.Anim.FLY, 40.0, 3.9, 0.7, 0.1], "loaf": [Kitten.Anim.LOAF, 30.0, 3.4, 0.5, 0.15],
	"sleep": [Kitten.Anim.SLEEP, 30.0, 3.4, 0.45, 0.3], "lids": [Kitten.Anim.SLEEP, 20.0, 1.8, 0.45, 0.3],
	"stretch": [Kitten.Anim.STRETCH, 70.0, 3.8, 0.6, 0.1], "wave": [Kitten.Anim.WAVE, 15.0, 3.6, 0.7, 0.1],
	"roll": [Kitten.Anim.ROLL, 30.0, 3.6, 0.5, 0.2], "groom": [Kitten.Anim.GROOM, 30.0, 3.6, 0.7, 0.1],
	"dance": [Kitten.Anim.DANCE, 20.0, 3.8, 0.7, 0.1], "spell": [Kitten.Anim.MAGIC_SPELL, 25.0, 3.6, 0.72, 0.1],
	"bow": [Kitten.Anim.ROYAL_BOW, 60.0, 3.8, 0.7, 0.1],
}

var _vp: SubViewport


func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var path := KittenBreed.path_of(str(args.get("breed", "")))
	var shot := str(args.get("shot", ""))
	if shot == "" or not ResourceLoader.exists(path):
		print("cat_studio: needs --shot=FILE.png and --breed=NAME (no such cat: %s)" % path)
		quit(1)
		return
	var want := str(args.get("cells", FIRST))
	var cells: Array = CELLS.keys() if want == "all" else Array(want.split(","))
	for c: String in cells:
		if not CELLS.has(c):
			print("cat_studio: no cell '%s', only %s" % [c, ", ".join(CELLS.keys())])
			quit(1)
			return
	var looks: Array = []
	if args.has("looks"):
		looks = Array(str(args.looks).split(","))
		cells = looks.map(func(_l: String) -> String: return cells[0])
	_take(load(path) as KittenBreed, shot, cells, looks, str(args.get("outfit", "")), int(args.get("fur", 2)))


func _take(breed: KittenBreed, shot: String, cells: Array, looks: Array, outfit: String, fur: int) -> void:
	await process_frame
	_build_room()
	var k := Kitten.new()
	k.breed = breed
	k.fur_quality = fur
	k.scale = Vector3.ONE * MoveMetrics.KITTEN_SCALE
	_vp.add_child(k)
	if outfit != "":
		_dress(k, outfit.split(","))
	var cam := Camera3D.new()
	cam.fov = 30
	_vp.add_child(cam)
	cam.current = true
	var sheet := Image.create(SIZE.x * mini(COLS, cells.size()), SIZE.y * ceili(float(cells.size()) / COLS), false, Image.FORMAT_RGB8)
	for i in cells.size():
		var c: Array = CELLS[cells[i]]
		if not looks.is_empty():
			_dress(k, (looks[i] as String).split("+"))
		k.anim = c[0]
		k.gait_speed = 1.0
		k.set_face(Kitten.Face.HAPPY if cells[i] == "happy" else Kitten.Face.NORMAL, 5.0)
		var yaw := deg_to_rad(c[1])
		var at := Vector3(0, c[3], 0)
		cam.position = at + Vector3(sin(yaw) * cos(c[4]), sin(c[4]), cos(yaw) * cos(c[4])) * float(c[2])
		cam.look_at(at)
		k.look_at_point(cam.position if absf(c[1]) < 60.0 else Vector3(0, 0.8, 10))
		for f in 60:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := _vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, SIZE), Vector2i(i % COLS, i / COLS) * SIZE)
	var err := sheet.save_png(shot)
	print("cat_studio: %s, %d pictures, %d in a row: %s" % [shot if err == OK else "COULD NOT SAVE " + shot, cells.size(), COLS, ", ".join(looks if not looks.is_empty() else cells)])
	quit(0 if err == OK else 1)


func _dress(k: Kitten, ids: PackedStringArray) -> void:
	var wears := {}
	for id in ids:
		var it := OutfitCatalog.get_item(id)
		if it.is_empty():
			print("cat_studio: there is no outfit '%s'" % id)
			continue
		wears[OutfitCatalog.SLOT_NAMES[it.slot]] = id
	OutfitBuilder.dress(k, wears)


func _build_room() -> void:
	_vp = SubViewport.new()
	_vp.size = SIZE
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.95)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	sun.light_energy = 0.95
	sun.light_color = Color(1, 0.95, 0.88)
	sun.shadow_enabled = true
	_vp.add_child(sun)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(12, 12)
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.45, 0.68, 0.36)
	grass.roughness = 1.0
	var ground := MeshInstance3D.new()
	ground.mesh = floor_mesh
	ground.material_override = grass
	_vp.add_child(ground)

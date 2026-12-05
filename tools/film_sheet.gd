extends SceneTree
## Puts the pictures of a film (--kittycornfilm=DIR, --hairfilm=DIR, --flyfilm=DIR...) on one
## sheet, in order from left to right, so that a whole scene can be looked at in one go.
##
##   godot --headless --path . -s res://tools/film_sheet.gd -- --dir=FILM --shot=sheet.png --every=4
##
## Options: --every=4           every so many pictures (default 1)
##          --pick=f08,f12,f15  just these
##          --cols=3 --width=640   how many in a row and how wide each one is

func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	quit(0 if _make(args) else 1)


func _make(args: Dictionary) -> bool:
	var dir := str(args.get("dir", ""))
	var shot := str(args.get("shot", ""))
	if shot == "" or not DirAccess.dir_exists_absolute(dir):
		print("film_sheet: needs --dir=FOLDER (with pictures in it) and --shot=FILE.png")
		return false
	var names: Array[String] = []
	if args.has("pick"):
		for n in str(args.pick).split(","):
			names.append(n.trim_suffix(".png"))
	else:
		var all: Array[String] = []
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".png"):
				all.append(f.get_basename())
		# (f9 before f10 and f99 before f100.)
		all.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
		for i in range(0, all.size(), maxi(1, int(args.get("every", 1)))):
			names.append(all[i])
	var cols := maxi(1, int(args.get("cols", 3)))
	var w := int(args.get("width", 640))
	var h := 0
	var sheet: Image
	var there: Array[String] = []
	for n in names:
		var img := Image.load_from_file(dir.path_join(n + ".png"))
		if img == null:
			print("film_sheet: no picture '%s'" % n)
			continue
		img.convert(Image.FORMAT_RGB8)
		if sheet == null:
			h = roundi(float(w) * img.get_height() / img.get_width())
			sheet = Image.create(w * mini(cols, names.size()), h * ceili(float(names.size()) / cols), false, Image.FORMAT_RGB8)
		img.resize(w, h, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(0, 0, w, h), Vector2i(there.size() % cols * w, there.size() / cols * h))
		there.append(n)
	if sheet == null or sheet.save_png(shot) != OK:
		print("film_sheet: nothing made")
		return false
	print("film_sheet: %s, %d in a row: %s" % [shot, cols, ", ".join(there)])
	return true

class_name UiPictures
extends RefCounted
## The menus' little pictures (puffy icons, trophies, course dioramas, portraits,
## outfits), made beforehand. They are real 3D shots of the game's own models, and
## taking one while she plays costs a hiccup and lets it pop up late in an open menu.
## So they are taken once on the PC and shipped in `pictures.res`.
##
## UiPuff, UiStage and OutfitIcons look here first. What isn't in the book (a new icon,
## her own kitten) is still made on the spot, so nothing ever goes missing.
##
## After changing how an icon, a prop, an outfit or a critter looks, make the book again:
##   bash tools/bake_pictures.sh
## or, when only some of them changed (the kittens, say):
##   ONLY=cat:,class: bash tools/bake_pictures.sh

const BOOK := "res://world/ui/pictures.res"

static var _book: Dictionary = {}     # name -> WebP bytes
static var _ready_pics: Dictionary = {}    # name -> Image, unpacked and waiting
static var _lock := Mutex.new()
static var _opened := false
## Where `--bake=<folder>` puts new pictures; "" = this is an ordinary game.
static var _bake := ""
## With `--bake-only=cat:,class:`: only UiStage's pictures whose names start with one of these.
static var _only: PackedStringArray = []
## Names that had to be made on the spot (`--bake` and `--picturemiss` list them).
static var missed: Array[String] = []


## Unpacks the book in the background while the game starts.
static func open() -> void:
	if _opened:
		return
	_opened = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bake="):
			_bake = a.trim_prefix("--bake=")
		elif a.begins_with("--bake-only="):
			_only = a.trim_prefix("--bake-only=").split(",", false)
	if _bake != "" or DisplayServer.get_name() == "headless" or not ResourceLoader.exists(BOOK):
		return
	var book := load(BOOK) as UiPictureBook
	if book == null:
		return
	_book = book.pics
	# Outfits, rides and critters are shown one page at a time. Only decode those on demand.
	var startup := _book.keys().filter(func(n: String) -> bool:
		return not n.begins_with("outfit_") and not n.begins_with("shot_critter:") and not n.begins_with("shot_ride:"))
	Background.run(_unpack_all.bind(startup), "pictures")


static func _unpack_all(names: Array) -> void:
	for n: String in names:
		_lock.lock()
		var bytes: Variant = _book.get(n)
		_lock.unlock()
		if bytes == null:
			continue
		var img := _unpack(bytes)
		_lock.lock()
		if _book.has(n):
			_ready_pics[n] = img
			_book.erase(n)
		_lock.unlock()


static func _unpack(bytes: PackedByteArray) -> Image:
	var img := Image.new()
	img.load_webp_from_buffer(bytes)
	img.generate_mipmaps()
	return img


static func has(name: String) -> bool:
	open()
	_lock.lock()
	var yes := _ready_pics.has(name) or _book.has(name)
	_lock.unlock()
	return yes


## The picture called `name`, or null if the book hasn't got it. (Whoever asks keeps it.)
static func take(name: String) -> Texture2D:
	open()
	_lock.lock()
	var img: Image = _ready_pics.get(name)
	_ready_pics.erase(name)
	var bytes: Variant = null
	if img == null:
		bytes = _book.get(name)
		_book.erase(name)
	_lock.unlock()
	if img == null and bytes != null:
		img = _unpack(bytes)
	return ImageTexture.create_from_image(img) if img and not img.is_empty() else null


## A picture has just been made on the spot.
static func made(name: String, img: Image) -> void:
	missed.append(name)
	if _bake == "" or img == null or img.is_empty() or not _asked_for(name.trim_prefix("shot_")):
		return
	var one := img.duplicate() as Image
	one.clear_mipmaps()
	one.fix_alpha_edges()
	var f := FileAccess.open(_bake.path_join(name.sha1_text() + ".pic"), FileAccess.WRITE)
	f.store_var([name, one.save_webp_to_buffer(false)])


## Asks for everything there is a list of (`--bake=<folder> --bake-all`); the icons the
## menus draw themselves come along when those menus are opened.
static func bake_all(tree: SceneTree) -> void:
	for what in _stage_names():
		if _asked_for(what):
			UiStage.shot(what)
	if not _only.is_empty():
		await _all_taken(tree)
		tree.quit()
		return
	for it in OutfitCatalog.items():
		if not str(it.id).begins_with("coat_"):
			OutfitIcons.request(str(it.id))
	# Little icons that only turn up now and then (a locked course, a rival's face...).
	var page := Control.new()
	page.draw.connect(_draw_rare.bind(page))
	tree.root.add_child.call_deferred(page)
	await _all_taken(tree)
	tree.quit()


static func _asked_for(what: String) -> bool:
	if _only.is_empty():
		return true
	for start in _only:
		if what.begins_with(start):
			return true
	return false


static func _all_taken(tree: SceneTree) -> void:
	while not UiStage._queue.is_empty() or UiStage._taking != "" or not OutfitIcons._queue.is_empty():
		await tree.create_timer(0.5).timeout
	await tree.create_timer(1.5).timeout


## Every picture UiStage takes that there is a list of.
static func _stage_names() -> Array[String]:
	var out: Array[String] = []
	for what: String in ["fish", "yarn", "star", "trophy", "crown", "medal1", "medal2", "medal3", "course:whisker_cup"]:
		out.append(what)
	for c in RaceDefs.COURSES:
		out.append("course:" + str(c.id))
	for c in TeacherNpc.CLASSES:
		for k in 3:
			out.append("class:%s:%d" % [c.id, k])
	for k: String in Dolphin.ALL_KINDS:
		for skin: String in Dolphin.SKIN_PALETTES:
			out.append("ride:%s:%s" % [k, skin])
	for f in ResourceLoader.list_directory("res://kittens/breeds"):
		out.append("cat:" + f.get_basename())
	out.append("cat:kittycorn")
	for c in CritterCatalog.ALL:
		out.append("critter:" + c.id)
	return out


static func _draw_rare(page: Control) -> void:
	for id: String in KidUi.BIOME_TINTS:
		KidUi.draw_icon(page, id, Vector2.ZERO, 10.0, (KidUi.BIOME_TINTS[id] as Color).lerp(Color.WHITE, 0.80))
	for id: String in WorldMapUI.BIOME_COLORS:
		KidUi.draw_icon(page, id, Vector2.ZERO, 10.0, (WorldMapUI.BIOME_COLORS[id] as Color).lerp(Color.WHITE, 0.82))
	for r in RaceDefs.RIVAL_POOL:
		RaceUiArt.draw_cat_dot(page, Vector2.ZERO, 10.0, r.dot)
	for k in 4:
		SchoolHud.draw_emblem(page, k, Vector2.ZERO, 10.0)
	CatCreatorUI.icon3d(page, "close", Vector2.ZERO, 10.0, Color.WHITE)

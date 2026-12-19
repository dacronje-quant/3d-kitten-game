extends SceneTree
## godot --headless --script tools/test_wardrobe.gd -- --fresh
## Test the saved thumbnails and the same hit boxes used by touch and mouse.

var failures := 0
var closed := false
var edit_requested := false


func _init() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		print("FAIL ", message)
		failures += 1


func _run() -> void:
	var game := root.get_node("Game")
	if not game.fresh:
		push_error("Run with -- --fresh so no saved outfits change.")
		quit(2)
		return
	_check_pictures()
	# Thousands of taps in a single frame would queue overlapping audio on exit.
	root.get_node("Sfx")._streams.clear()
	var ui = load("res://world/outfits/wardrobe_ui.gd").new()
	root.add_child(ui)
	ui._open_t = 1.0
	ui.closed.connect(func() -> void: closed = true)
	ui.edit_cat_requested.connect(func() -> void: edit_requested = true)
	game.owned.clear()
	for i in OutfitCatalog.SLOT_NAMES.size():
		ui._tap(ui._tab_center(i))
		_check(ui._slot_items().size() == 1, "empty tab %d" % i)
	for item in OutfitCatalog.items():
		game.owned[item.id] = true
	var taps := 0
	for screen in [Vector2(1600, 960), Vector2(1600, 1200), Vector2(1850, 960), Vector2(2133, 960)]:
		ui.size = screen
		ui._sync_clip_rect()
		for i in OutfitCatalog.SLOT_NAMES.size():
			ui._tap(ui._tab_center(i))
			_check(ui.slot == i and ui._scroll == 0, "select tab %d" % i)
			var slot: String = OutfitCatalog.SLOT_NAMES[i]
			var list: Array[String] = ui._slot_items()
			var grid: Rect2 = ui._grid_rect()
			for j in range(1, list.size()):
				ui._scroll = 0
				var card: Rect2 = ui._chip_local_rect(j)
				ui._scroll = clampf(card.position.y - 8, 0, ui._max_scroll())
				card = ui._chip_local_rect(j)
				card.position += grid.position
				_check(grid.encloses(card), "clipped card " + list[j])
				ui._tap(card.get_center())
				_check(game.equipped.get(slot) == list[j], "equip " + list[j])
				taps += 1
			ui._scroll = 0
			ui._tap(grid.position + ui._chip_local_rect(0).get_center())
			_check(not game.equipped.has(slot), "unequip " + slot)
		ui._tap(ui._edit_cat_rect().get_center())
		ui._tap(ui._close_center())
		_check(edit_requested and closed, "edit cat and close")
		edit_requested = false
		closed = false
	print("Wardrobe: %d item taps, %d failures" % [taps, failures])
	ui.free()
	quit(1 if failures else 0)


func _check_pictures() -> void:
	var book := load("res://world/ui/pictures.res") as UiPictureBook
	for item in OutfitCatalog.items():
		if item.slot == OutfitCatalog.Slot.COAT:
			continue  # Special coats are photographed live on the player's kitten.
		var key := "outfit_" + str(item.id)
		if not book.pics.has(key):
			_check(false, "missing " + key)
			continue
		var image := Image.new()
		if image.load_webp_from_buffer(book.pics[key]) != OK:
			_check(false, "unreadable " + key)
			continue
		var used := image.get_used_rect()
		var inside := Rect2i(Vector2i.ZERO, image.get_size()).grow(-1)
		_check(used.has_area() and inside.encloses(used), "empty or cropped " + key)

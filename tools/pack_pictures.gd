extends Node
## Puts the pictures `--bake=<folder>` made into the book the game ships with
## (see tools/bake_pictures.sh):
##   godot --headless res://tools/pack_pictures.tscn -- <folder> [--merge]
## --merge keeps the pictures of the old book that aren't in the folder.

func _ready() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	var book := UiPictureBook.new()
	if OS.get_cmdline_user_args().has("--merge"):
		book.pics = (load(UiPictures.BOOK) as UiPictureBook).pics.duplicate()
	var bytes := 0
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".pic"):
			var e: Array = FileAccess.open(dir.path_join(f), FileAccess.READ).get_var()
			book.pics[e[0]] = e[1]
	var names := book.pics.keys()
	names.sort()
	var sorted := {}
	for n: String in names:
		sorted[n] = book.pics[n]
		bytes += (book.pics[n] as PackedByteArray).size()
	book.pics = sorted
	var err := ResourceSaver.save(book, UiPictures.BOOK)
	print("%d pictures, %d KB -> %s (%s)" % [names.size(), bytes / 1024, UiPictures.BOOK, error_string(err)])
	get_tree().quit(err)

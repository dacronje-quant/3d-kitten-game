extends Node
## Loads every script under res://world and res://kittens and reports any that
## fail to compile (runs as a scene so the autoloads exist):
##   godot --headless --path . res://tools/check_scripts.tscn

func _ready() -> void:
	var bad := 0
	var count := 0
	for dir in ["res://world", "res://kittens", "res://tools"]:
		for path in _scripts(dir):
			count += 1
			var s := load(path) as Script
			if s == null or not s.can_instantiate():
				print("BROKEN ", path)
				bad += 1
	bad += _check_export_safe()
	print("checked %d scripts, %d broken" % [count, bad])
	get_tree().quit(1 if bad > 0 else 0)


## The Android export leaves out tools/ and docs/ (export_presets.cfg), so a
## game script that names a class defined there compiles here but breaks on
## the tablet. Report any such use.
func _check_export_safe() -> int:
	var bad := 0
	var game_scripts: Array[String] = []
	for dir in ["res://world", "res://kittens", "res://demo"]:
		if DirAccess.dir_exists_absolute(dir):
			game_scripts.append_array(_scripts(dir))
	for c in ProjectSettings.get_global_class_list():
		var path: String = c.path
		if not (path.begins_with("res://tools/") or path.begins_with("res://docs/")):
			continue
		var re := RegEx.create_from_string("\\b%s\\b" % c["class"])
		for gp in game_scripts:
			if re.search(FileAccess.get_file_as_string(gp)):
				print("NOT EXPORTED ", gp, " uses ", c["class"], " from ", path, " (left out of the Android build)")
				bad += 1
	return bad


func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	return out

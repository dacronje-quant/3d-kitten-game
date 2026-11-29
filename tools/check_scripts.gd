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
	print("checked %d scripts, %d broken" % [count, bad])
	get_tree().quit(1 if bad > 0 else 0)


func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	return out

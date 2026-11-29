extends Node
## Regenerates every ClimbPath in a scene and saves the result back into the
## .tscn (same as pressing Regenerate in the editor). Prints the hop report.
## Runs as a scene so the Game autoload exists:
##   godot --headless --path . res://tools/bake_world.tscn -- res://world/home_meadow.tscn

func _ready() -> void:
	var path := "res://world/home_meadow.tscn"
	for a in OS.get_cmdline_user_args():
		if a.ends_with(".tscn"):
			path = a
	var packed: PackedScene = load(path)
	var root := packed.instantiate()
	var count := 0
	if "--sweep" in OS.get_cmdline_user_args():
		_sweep(_find(root)[0], root)
		root.free()
		get_tree().quit()
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			_find(root)[0].seed = int(a.substr(7))
	for climb in _find(root):
		climb.verbose = "--verbose" in OS.get_cmdline_user_args()
		climb.generate(root)
		count += 1
		print("== %s  seed %d  platforms %d" % [root.get_path_to(climb), climb.seed, climb.route().size()])
		print(climb.describe())
		var worst := 0.0
		for h in climb.report:
			worst = maxf(worst, maxf(h.rise / h.limit_rise, h.gap / maxf(h.limit_gap, 0.01)))
		print("hardest hop uses %.0f%% of the kitten's limit" % (worst * 100.0))
	var out := PackedScene.new()
	var err := out.pack(root)
	if err == OK:
		err = ResourceSaver.save(out, path)
	print("baked %d climb(s) into %s -> %s" % [count, path, error_string(err)])
	root.free()
	get_tree().quit(0 if err == OK else 1)


func _find(n: Node) -> Array[ClimbPath]:
	var out: Array[ClimbPath] = []
	if n is ClimbPath:
		out.append(n)
	for c in n.get_children():
		out.append_array(_find(c))
	return out


func _sweep(climb: ClimbPath, root: Node) -> void:
	for sd in range(1, 41):
		climb.seed = sd
		climb.generate(root)
		var counts := {}
		var yarn := 0
		for c in climb.get_children():
			if c is ClimbPlatform:
				var k: String = ClimbPlatform.Style.keys()[c.style]
				counts[k] = counts.get(k, 0) + 1
			elif c is GoldenYarn:
				yarn += 1
		var worst := 0.0
		for h in climb.report:
			worst = maxf(worst, maxf(h.rise / h.limit_rise, h.gap / maxf(h.limit_gap, 0.01)))
		print("seed %2d  hops %2d  yarn %d  worst %.0f%%  %s" % [sd, climb.report.size(), yarn, worst * 100.0, counts])

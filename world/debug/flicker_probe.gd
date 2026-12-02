class_name FlickerProbe
extends Node
## Photographs the game from a few hundred spots, each time with the camera creeping
## forward two millimetres a frame. Between two such pictures nothing should jump: a
## pixel that changes and changes straight back is shimmering (two surfaces in one
## place, a shadow that crawls, a light that blinks).
##
##   --flickerprobe=DIR[,hub|races|school|islands]
##
## writes DIR/<spot>/0.png...; compare the pictures of each spot afterwards.
## Lives under world/ because the game references it and the Android export leaves
## tools/ out.

const FRAMES := 7
const STEP := 0.002

var dir := ""
var what := "all"
var meadow: Node3D
var player: KittenPlayer
var streamer: IslandStreamer
var _cam: Camera3D


func run() -> void:
	_cam = Camera3D.new()
	_cam.fov = 62.0
	_cam.near = 0.18
	_cam.far = 1400.0
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_cam)
	await get_tree().create_timer(1.0).timeout
	if what in ["all", "hub"]:
		await _ring("hub", Vector3(0, 0, 4), [14.0, 26.0], 8)
	if what in ["all", "races"]:
		for c in RaceDefs.COURSES:
			var arena := RaceArena.enter(player, null, str(c.id), false)
			await get_tree().create_timer(0.8).timeout
			_cam.far = 5200.0
			var wps: Array = arena._course_data.waypoints
			var n := 0
			for i in wps.size():
				var a := arena.global_position + (wps[i] as Vector3)
				var b := arena.global_position + (wps[mini(i + 1, wps.size() - 1)] as Vector3)
				for k in maxi(1, int(a.distance_to(b) / 11.0)):
					var p := a.lerp(b, float(k) / maxf(1.0, a.distance_to(b) / 11.0))
					await _shoot("race_%s_%02d" % [c.id, n], p + Vector3(0, 3.3, 7.0), p + Vector3(0, 0.6, -6.0))
					n += 1
			arena.return_to_island(true)
			_cam.far = 1400.0
			await get_tree().create_timer(0.2).timeout
	if what in ["all", "school"]:
		for id in ["stop_go", "copy_teacher", "color_dash"]:
			SchoolArena.enter(player, meadow.get_node_or_null("CatSchool") as Node3D, id)
			await get_tree().create_timer(0.8).timeout
			SchoolArena.active.skip_intro()
			var o := SchoolArena.active.global_position
			_cam.far = 5200.0
			await _shoot("class_%s_0" % id, o + Vector3(0, 3.6, 14), o + Vector3(0, 0.6, -8))
			await _shoot("class_%s_1" % id, o + Vector3(6, 3.0, 4), o + Vector3(-2, 0.6, -10))
			SchoolArena.active.return_to_school()
			await get_tree().create_timer(0.3).timeout
		_cam.far = 1400.0
	if what in ["all", "islands"]:
		for c in RaceDefs.COURSES:
			if str(c.id) == "home_meadow":
				continue
			streamer.pinned = str(c.id)
			var isl := streamer.ensure_loaded(str(c.id))
			player.place_at(isl.landing().global_position + Vector3.UP * 0.3)
			await get_tree().create_timer(1.2).timeout
			await _ring("isle_" + str(c.id), isl.global_position, [16.0, 28.0], 6)
	get_tree().quit()


## Round a place at several distances, looking in and along.
func _ring(name: String, mid: Vector3, radii: Array, count: int) -> void:
	for r: float in radii:
		for k in count:
			var a := TAU * float(k) / count + r
			var at := mid + Vector3(cos(a) * r, 0, sin(a) * r)
			var y := _ground(at)
			if is_nan(y):
				continue
			at.y = y + 2.6
			await _shoot("%s_%d_%d" % [name, int(r), k], at, mid + Vector3(0, y - mid.y + 1.0, 0))


func _ground(at: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 140.0, at + Vector3.DOWN * 40.0, Layers.WORLD)
	var h := meadow.get_world_3d().direct_space_state.intersect_ray(q)
	return float(h.position.y) if not h.is_empty() else NAN


func _shoot(name: String, at: Vector3, look: Vector3) -> void:
	_cam.look_at_from_position(at, look)
	_cam.current = true
	DirAccess.make_dir_recursive_absolute(dir + "/" + name)
	for k in 3:
		await get_tree().process_frame
	# (Time stands still for the shaders as well: whatever changes now is shimmer.)
	get_tree().paused = true
	Engine.time_scale = 0.0
	await get_tree().process_frame
	var fwd := -_cam.global_basis.z
	for k in FRAMES:
		_cam.global_position = at + fwd * STEP * float(k)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s/%d.png" % [dir, name, k])
	Engine.time_scale = 1.0
	get_tree().paused = false

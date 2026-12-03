class_name PerfProbe
extends Node
## `--perf` (with `--perf-frames=N`): after a warm-up, averages frame time,
## render CPU/GPU time (where the driver reports it) and draw calls over N
## frames, prints one line and quits. Most useful on the tablet itself.
## Lives under world/ (not tools/) because the game references it and the
## Android export leaves tools/ out.
## Run windowed with `--disable-vsync` so frames are not capped.

var frames := 300
## Seconds before it starts to count.
var warmup := 2.5
var _n := 0
var _wait := 0.0
var _cpu := 0.0
var _gpu := 0.0
var _rcpu := 0.0
var _draws := 0.0
var _prims := 0.0
var _objs := 0.0
var _worst := 0.0
var _t0 := 0


func _ready() -> void:
	process_priority = 1000
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _process(delta: float) -> void:
	_wait += delta
	if _wait < warmup:
		return
	_n += 1
	if _n == 1:
		_t0 = Time.get_ticks_usec()
		return
	var vp := get_viewport().get_viewport_rid()
	var cpu := (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	_cpu += cpu
	_worst = maxf(_worst, cpu)
	_gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	_rcpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
	_draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	_objs += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	if _n == frames + 1:
		var k := 1.0 / frames
		var fps := frames / ((Time.get_ticks_usec() - _t0) / 1000000.0)
		print("PERF frame %.2f ms (worst %.2f)  render-cpu %.2f ms  gpu %.2f ms  draws %d  prims %dk  objects %d  fps %.0f" % [
			_cpu * k, _worst, _rcpu * k, _gpu * k, roundi(_draws * k), roundi(_prims * k / 1000.0), roundi(_objs * k), fps])
		get_tree().quit()

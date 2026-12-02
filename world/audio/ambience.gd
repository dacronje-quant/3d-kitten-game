class_name Ambience
extends Node
## Layered procedural biome ambience + acoustic bus controller.
## Synthesizes 4 lightweight seamlessly looping mono beds once at startup
## (ocean surf, high-altitude breeze, night crickets, wizard tower arcane hum)
## and crossfades them smoothly based on altitude, biome, time of day, and
## indoor/tower acoustic zones while driving Sfx reverb and Music low-pass.

const RATE := 11025
const SILENT_DB := -60.0

var _players: Dictionary = {}   # id -> AudioStreamPlayer
var _gains: Dictionary = {}     # id -> float (0..1)
var _targets: Dictionary = {}   # id -> float (0..1)
var _probe_t := 0.0
## The loops are synthesised on a worker thread (about 14 s of audio, which
## would stall the first frame on the tablet); they start once it finishes.
var _task := -1
var _beds: Dictionary = {}

var last_reverb := 0.0
var last_lowpass := 20000.0


func _ready() -> void:
	add_to_group("ambience")
	_task = WorkerThreadPool.add_task(_build_beds, false, "Ambience loops")


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	for p in _players.values():
		var ap := p as AudioStreamPlayer
		if ap:
			ap.stop()
			ap.stream = null
	_players.clear()
	if is_instance_valid(Sfx):
		Sfx.set_reverb(0.0)
	if is_instance_valid(Music):
		Music.set_lowpass(20000.0)


func _build_beds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242

	# 1. Ocean surf: 4.0s seamless wave-swell low-pass pink noise.
	var lp := 0.0
	var surf := _make_loop(4.0, func(t: float, dur: float) -> float:
		lp = lerpf(lp, rng.randf() * 2.0 - 1.0, 0.14)
		var swell := 0.55 + 0.45 * sin(TAU * t / dur)
		var crest := 0.8 + 0.2 * sin(TAU * 2.0 * t / dur + 0.7)
		return lp * 2.2 * swell * crest)

	# 2. High-altitude / meadow breeze: 4.0s gentle airy whisper.
	var w1 := 0.0
	var w2 := 0.0
	var breeze := _make_loop(4.0, func(t: float, dur: float) -> float:
		var n := rng.randf() * 2.0 - 1.0
		w1 = lerpf(w1, n, 0.22)
		w2 = lerpf(w2, w1, 0.06)
		var gust := 0.6 + 0.4 * sin(TAU * t / dur + 1.1)
		return (w1 - w2) * 2.8 * gust)

	# 3. Night crickets: 3.0s cozy rhythmic dual-tone chirps.
	var crickets := _make_loop(3.0, func(t: float, dur: float) -> float:
		var pulse := fmod(t, 0.75)
		var env := 0.0
		if pulse < 0.14:
			env = sin(PI * pulse / 0.14) * (0.5 + 0.5 * sin(TAU * 36.0 * pulse))
		elif pulse > 0.20 and pulse < 0.34:
			var p2 := pulse - 0.20
			env = sin(PI * p2 / 0.14) * (0.5 + 0.5 * sin(TAU * 36.0 * p2)) * 0.85
		return (sin(TAU * 3650.0 * t) * 0.55 + sin(TAU * 4120.0 * t) * 0.45) * env * 0.42)

	# 4. Arcane tower hum: 3.0s warm harmonic shimmer drone.
	var arcane := _make_loop(3.0, func(t: float, dur: float) -> float:
		var breath := 0.75 + 0.25 * sin(TAU * t / dur)
		var v := sin(TAU * 110.0 * t) * 0.45 + sin(TAU * 165.0 * t) * 0.30 + sin(TAU * 220.0 * t) * 0.18 + sin(TAU * 330.0 * t) * 0.08
		return v * breath * 0.55)

	_beds = {"surf": surf, "breeze": breeze, "crickets": crickets, "arcane": arcane}


## Main thread, once the loops are ready: one silent player per bed.
func _start_beds() -> void:
	var beds := _beds
	for id: String in beds:
		var ap := AudioStreamPlayer.new()
		ap.name = "Amb_" + id
		ap.bus = Sfx.BUS_NAME
		ap.stream = beds[id]
		ap.volume_db = SILENT_DB
		add_child(ap)
		ap.play()
		_players[id] = ap
		_gains[id] = 0.0
		_targets[id] = 0.0


func _make_loop(duration: float, gen: Callable) -> AudioStreamWAV:
	var n := int(duration * RATE)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in n:
		samples[i] = clampf(float(gen.call(float(i) / RATE, duration)), -1.0, 1.0)
	# Short 60ms crossfade at the seam so every loop is click-free.
	var fade := mini(int(0.06 * RATE), n / 4)
	for i in fade:
		var k := float(i) / float(fade)
		var tail := samples[n - fade + i]
		samples[i] = lerpf(tail, samples[i], k)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = n
	s.data = data
	return s


func _process(delta: float) -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_start_beds()
	_probe_t -= delta
	if _probe_t <= 0.0:
		_probe_t = 0.12
		_update_environment()
	var k := 1.0 - exp(-delta * 2.8)
	for id: String in _players:
		var cur := float(_gains[id])
		var tgt := float(_targets[id])
		if absf(cur - tgt) > 0.001:
			cur = lerpf(cur, tgt, k)
			_gains[id] = cur
			var ap := _players[id] as AudioStreamPlayer
			ap.volume_db = SILENT_DB if cur < 0.004 else linear_to_db(cur)


func _update_environment() -> void:
	var player := get_tree().get_first_node_in_group("player") as KittenPlayer
	if player == null:
		return
	var p := player.global_position
	var indoor := player.camera != null and player.camera.indoor > 0
	var menu_open := player.has_overlay_open() \
		or player.activity is WardrobeSpot \
		or player.activity is RidePicker \
		or player.activity is TeacherNpc \
		or player.activity is RaceGate
	var wading_deep := p.y < player.sea_level - 0.15

	var in_tower := false
	var in_temple := false
	for lm in get_tree().get_nodes_in_group("landmarks"):
		var l := lm as Landmark
		if l == null:
			continue
		if l.interior and l.is_inside(p):
			in_tower = true
		elif l is JungleTemple and p.distance_to(l.global_position) < 16.0:
			in_temple = true

	# Dynamic audio bus FX (#22): reverb in stone interiors, low-pass in rooms/menus/water.
	last_reverb = 0.34 if (in_tower or in_temple) else (0.12 if indoor else 0.0)
	Sfx.set_reverb(last_reverb)
	last_lowpass = 1050.0 if wading_deep else (1350.0 if menu_open else (1800.0 if indoor else 20000.0))
	Music.set_lowpass(last_lowpass)

	# Layered ambience targets (#23), kept gentle so music stays primary.
	var isl := Game.current_island
	var dn := get_tree().get_first_node_in_group("day_night") as DayNight
	var night := dn.amount if dn else 0.0

	var surf_w := 0.0
	if not indoor and not in_tower and p.y < 10.0:
		var coast_h := 1.0 - smoothstep(1.5, 9.5, p.y)
		var biome_mult := 1.0 if isl in ["sea", "beach_bay"] else (0.65 if isl == "home_meadow" else 0.45)
		surf_w = 0.095 * coast_h * biome_mult

	var breeze_w := 0.0
	if not indoor and not in_tower:
		var alt := smoothstep(6.0, 26.0, p.y)
		var snowy := 0.05 if isl in ["snowy_peaks", "sky_castle"] else 0.018
		breeze_w = snowy + 0.08 * alt

	var cricket_w := 0.0
	if not indoor and not in_tower and isl in ["home_meadow", "beach_bay", "mushroom_forest", "fairy_ballet", "jungle_forest"]:
		cricket_w = 0.065 * smoothstep(0.55, 0.92, night) * (1.0 - smoothstep(8.0, 20.0, p.y))

	var arcane_w := 0.055 if in_tower else 0.0

	_targets["surf"] = surf_w
	_targets["breeze"] = breeze_w
	_targets["crickets"] = cricket_w
	_targets["arcane"] = arcane_w

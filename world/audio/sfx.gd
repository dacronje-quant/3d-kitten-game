extends Node
## Autoload "Sfx": tiny procedural sound effects (no audio files). Every sound
## is synthesised once at startup into an AudioStreamWAV, then played from a
## small pool of players.
##
##   Sfx.play("boing", position, pitch)   3D sound at a world position
##   Sfx.play("coin")                     2D (UI) sound
##   Sfx.note(i, position)                marimba note i of a pentatonic scale
##
## Mute lives in Game.flags["muted"] and is applied to the Master bus.

const RATE := 22050
const BUS_NAME := "Sfx"
## C major pentatonic over two octaves (Hz), used by the music tiles.
const SCALE: Array[float] = [261.6, 293.7, 329.6, 392.0, 440.0, 523.3, 587.3, 659.3, 784.0, 880.0]

var _streams: Dictionary = {}
var _notes: Array[AudioStreamWAV] = []
var _pool3d: Array[AudioStreamPlayer3D] = []
var _pool2d: Array[AudioStreamPlayer] = []
var _next3d := 0
var _next2d := 0
var _phase: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _lp := 0.0
var _reverb: AudioEffectReverb
var _reverb_idx := -1
var _reverb_cur := 0.0
var _reverb_target := 0.0
var _user_vol := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus()
	for i in 10:
		var p := AudioStreamPlayer3D.new()
		p.bus = BUS_NAME
		p.unit_size = 6.0
		p.max_distance = 60.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p)
		_pool3d.append(p)
	for i in 5:
		var p := AudioStreamPlayer.new()
		p.bus = BUS_NAME
		add_child(p)
		_pool2d.append(p)
	_build_all()
	apply_mute()


func _ensure_bus() -> void:
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx == -1:
		idx = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_NAME)
		AudioServer.set_bus_send(idx, "Master")
	for e in AudioServer.get_bus_effect_count(idx):
		if AudioServer.get_bus_effect(idx, e) is AudioEffectReverb:
			_reverb = AudioServer.get_bus_effect(idx, e) as AudioEffectReverb
			_reverb_idx = e
			break
	if _reverb == null:
		_reverb = AudioEffectReverb.new()
		_reverb.room_size = 0.72
		_reverb.damping = 0.45
		_reverb.spread = 0.85
		_reverb.dry = 1.0
		_reverb.wet = 0.0
		_reverb_idx = AudioServer.get_bus_effect_count(idx)
		AudioServer.add_bus_effect(idx, _reverb, _reverb_idx)
	AudioServer.set_bus_effect_enabled(idx, _reverb_idx, false)


func _process(delta: float) -> void:
	if absf(_reverb_cur - _reverb_target) < 0.002:
		return
	_reverb_cur = lerpf(_reverb_cur, _reverb_target, 1.0 - exp(-delta * 4.5))
	if absf(_reverb_cur - _reverb_target) < 0.002:
		_reverb_cur = _reverb_target
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx != -1 and _reverb and _reverb_idx >= 0:
		_reverb.wet = _reverb_cur
		AudioServer.set_bus_effect_enabled(idx, _reverb_idx, _reverb_cur > 0.004)


func set_user_volume(linear: float) -> void:
	_user_vol = clampf(linear, 0.0, 1.0)
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx == -1:
		return
	AudioServer.set_bus_mute(idx, _user_vol <= 0.01)
	if _user_vol > 0.01:
		AudioServer.set_bus_volume_db(idx, linear_to_db(_user_vol))


func set_reverb(wet: float) -> void:
	_reverb_target = clampf(wet, 0.0, 0.45)


func _exit_tree() -> void:
	for p in _pool3d:
		p.stop()
		p.stream = null
	for p in _pool2d:
		p.stop()
		p.stream = null
	_streams.clear()
	_notes.clear()
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx != -1 and _reverb_idx >= 0 and _reverb_idx < AudioServer.get_bus_effect_count(idx):
		AudioServer.remove_bus_effect(idx, _reverb_idx)
	_reverb = null
	_reverb_idx = -1


func apply_mute() -> void:
	AudioServer.set_bus_mute(0, Game.has_flag("muted"))


func toggle_mute() -> void:
	Game.set_flag("muted", not Game.has_flag("muted"))
	apply_mute()


func play(sound: String, at: Variant = null, pitch := 1.0, volume_db := 0.0) -> void:
	var s: AudioStreamWAV = _streams.get(sound)
	if s == null:
		return
	if at is Vector3:
		var p := _pool3d[_next3d]
		_next3d = (_next3d + 1) % _pool3d.size()
		if not p.is_inside_tree():
			return
		p.global_position = at
		p.stream = s
		p.pitch_scale = pitch
		p.volume_db = volume_db
		p.play()
	else:
		var p := _pool2d[_next2d]
		_next2d = (_next2d + 1) % _pool2d.size()
		p.stream = s
		p.pitch_scale = pitch
		p.volume_db = volume_db
		p.play()


func note(i: int, at: Variant = null, duck_music := true, volume_db := -2.0) -> void:
	if _notes.is_empty():
		return
	if duck_music and is_instance_valid(Music):
		Music.duck(-10.0, 1.8)
	var ci := clampi(i, 0, _notes.size() - 1)
	var s := _notes[ci]
	var pitch: float = SCALE[ci] / SCALE[0]
	if at is Vector3:
		var p := _pool3d[_next3d]
		_next3d = (_next3d + 1) % _pool3d.size()
		p.global_position = at
		p.stream = s
		p.pitch_scale = pitch
		p.volume_db = volume_db
		p.play()
	else:
		var p := _pool2d[_next2d]
		_next2d = (_next2d + 1) % _pool2d.size()
		p.stream = s
		p.pitch_scale = pitch
		p.volume_db = volume_db
		p.play()


# ---------------------------------------------------------------------------
# Synthesis
# ---------------------------------------------------------------------------

func _build_all() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# Springy "boing": a sine sweeping up with a wobble.
	_streams.boing = _synth(0.42, func(t: float, d: float) -> float:
		var f := 180.0 + 520.0 * (1.0 - exp(-t * 9.0)) + 30.0 * sin(t * 60.0)
		return _osc(f, 0) * exp(-t * 6.0) * 0.8)
	# Coin: two bright quick notes.
	_streams.coin = _synth(0.22, func(t: float, d: float) -> float:
		var f := 988.0 if t < 0.07 else 1319.0
		return (_osc(f, 0) * 0.7 + _osc(f * 2.0, 1) * 0.2) * exp(-t * 14.0))
	# Pop: tiny bubble.
	_streams.pop = _synth(0.12, func(t: float, d: float) -> float:
		return _osc(500.0 + 1400.0 * t / 0.12, 0) * exp(-t * 30.0) * 0.8)
	# Whee: slide whistle up then down.
	_streams.whee = _synth(0.9, func(t: float, d: float) -> float:
		var f := 500.0 + 700.0 * sin(PI * clampf(t / 0.9, 0.0, 1.0)) + 12.0 * sin(t * 40.0)
		return _osc(f, 0) * smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.7, 0.9, t)) * 0.45)
	# Chime: sparkly arpeggio (yarn, chest, goals).
	_streams.chime = _synth(1.1, func(t: float, d: float) -> float:
		var v := 0.0
		var notes := [784.0, 988.0, 1175.0, 1568.0]
		for k in notes.size():
			var t0 := k * 0.09
			if t > t0:
				v += _bell(notes[k], t - t0) * 0.35
		return v)
	# Swoosh: soft noise sweep (cannon, dolphin leaps).
	_streams.swoosh = _synth(0.7, func(t: float, d: float) -> float:
		return _soft_noise(rng, 0.25) * sin(PI * t / 0.7) * 0.6)
	# One beat of a pair of wings: a soft, low puff of air.
	_streams.flap = _synth(0.26, func(t: float, d: float) -> float:
		var k := t / 0.26
		return (_soft_noise(rng, lerpf(0.22, 0.06, k)) * 0.9 + _osc(150.0 - 60.0 * k, 0) * 0.16) * sin(PI * pow(k, 0.6)) * (1.0 - k) * 1.5)
	# Splash.
	_streams.splash = _synth(0.6, func(t: float, d: float) -> float:
		return _soft_noise(rng, 0.35) * exp(-t * 7.0) * 0.8 + _osc(220.0 - 120.0 * t, 0) * exp(-t * 12.0) * 0.3)
	# Purr: low rumbling hum, for beds and food bowls.
	_streams.purr = _synth(1.4, func(t: float, d: float) -> float:
		var am := 0.55 + 0.45 * sin(TAU * 24.0 * t)
		var n := _soft_noise(rng, 0.08)
		return (n * 0.6 + _osc(50.0, 0) * 0.6) * am * sin(PI * t / 1.4) * 0.6)
	# Click: door, mirror, buttons.
	_streams.click = _synth(0.06, func(t: float, d: float) -> float:
		return _osc(1800.0, 0) * exp(-t * 80.0) * 0.6)
	# Sparkle: the mirror's coat change.
	_streams.sparkle = _synth(0.8, func(t: float, d: float) -> float:
		var v := 0.0
		for k in 6:
			var t0 := k * 0.07
			if t > t0:
				v += _bell(1400.0 + k * 220.0, t - t0) * 0.18
		return v)
	# Meow: a little pitch-bent "mrrow".
	_streams.meow = _synth(0.45, func(t: float, d: float) -> float:
		var k := t / 0.45
		var f := 520.0 + 380.0 * sin(PI * minf(k * 1.3, 1.0)) - 120.0 * k
		var v := _osc(f, 0) * 0.5 + _osc(f * 2.0, 1) * 0.25 + _osc(f * 3.0, 2) * 0.12
		return v * smoothstep(0.0, 0.04, t) * (1.0 - smoothstep(0.3, 0.45, t)) * 0.7)
	# Zap: a soft buzzy fizz falling in pitch (Wizard's Tower lasers and spikes).
	_streams.zap = _synth(0.35, func(t: float, d: float) -> float:
		var f := 900.0 - 1500.0 * t
		var buzz := signf(_osc(f, 0)) * 0.25 + _osc(f * 1.5, 1) * 0.3
		return (buzz + _soft_noise(rng, 0.15)) * exp(-t * 9.0) * 0.55)
	# Toy Trumpet: cheerful 3-note brassy toot fanfare.
	_streams.trumpet = _synth(0.75, func(t: float, d: float) -> float:
		var f := 523.3 if t < 0.18 else (659.3 if t < 0.36 else 784.0)
		var local := t if t < 0.18 else (t - 0.18 if t < 0.36 else t - 0.36)
		var len_n := 0.16 if t < 0.36 else 0.36
		var env := smoothstep(0.0, 0.015, local) * (1.0 - smoothstep(len_n * 0.65, len_n, local))
		var v := _osc(f, 0) * 0.45 + _osc(f * 2.0, 1) * 0.32 + _osc(f * 3.0, 2) * 0.18 + _osc(f * 4.0, 3) * 0.08
		return v * env * 0.75)
	# Rubber Duck quack: playful cartoon squeak-quack.
	_streams.quack = _synth(0.28, func(t: float, d: float) -> float:
		var k := t / 0.28
		var f := 640.0 - 240.0 * pow(k, 0.7) + 40.0 * sin(t * 95.0)
		var v := _osc(f, 0) * 0.45 + _osc(f * 2.0, 1) * 0.35 + _osc(f * 3.0, 2) * 0.2
		return v * smoothstep(0.0, 0.02, t) * (1.0 - smoothstep(0.16, 0.28, t)) * 0.7)
	# Badge / Level-Up fanfare: rising 5-note sparkle bell.
	_streams.badge = _synth(1.2, func(t: float, d: float) -> float:
		var v := 0.0
		var notes := [523.3, 659.3, 784.0, 1046.5, 1318.5]
		for k in notes.size():
			var t0 := k * 0.095
			if t > t0:
				v += _bell(notes[k], t - t0) * 0.32
		return v)
	# School bell: bright classic brass handbell double-ring.
	_streams.school_bell = _synth(0.95, func(t: float, d: float) -> float:
		var v := 0.0
		var hits := [1175.0, 1480.0, 1175.0, 1480.0]
		for k in hits.size():
			var t0 := k * 0.12
			if t > t0:
				v += _bell(hits[k], t - t0) * 0.28
		return v)
	# Playground whistle: playful trilling coach whistle for Stop/Go & Color Dash.
	_streams.whistle = _synth(0.38, func(t: float, d: float) -> float:
		var f := 2250.0 + 180.0 * sin(t * 95.0)
		var env := smoothstep(0.0, 0.025, t) * (1.0 - smoothstep(0.28, 0.38, t))
		return (_osc(f, 0) * 0.42 + _soft_noise(rng, 0.22) * 0.12) * env)
	# Surface-aware soft pawsteps and cushioned landing thuds.
	_streams.step_grass = _synth(0.055, func(t: float, d: float) -> float:
		var env := smoothstep(0.0, 0.008, t) * exp(-t * 48.0)
		return (_soft_noise(rng, 0.18) * 0.42 + _osc(145.0 - t * 400.0, 0) * 0.24) * env)
	_streams.step_wood = _synth(0.048, func(t: float, d: float) -> float:
		var env := smoothstep(0.0, 0.004, t) * exp(-t * 62.0)
		return (_osc(235.0 - t * 1100.0, 0) * 0.52 + _osc(470.0, 1) * 0.18 + _soft_noise(rng, 0.28) * 0.15) * env)
	_streams.step_sand = _synth(0.065, func(t: float, d: float) -> float:
		var env := smoothstep(0.0, 0.012, t) * exp(-t * 38.0)
		return (_soft_noise(rng, 0.38) * 0.45 + _osc(120.0, 0) * 0.14) * env)
	_streams.step_snow = _synth(0.072, func(t: float, d: float) -> float:
		var env := smoothstep(0.0, 0.014, t) * exp(-t * 34.0)
		var crunch := _soft_noise(rng, 0.52) * (0.38 + 0.18 * sin(t * 260.0))
		return (crunch + _osc(180.0, 0) * 0.12) * env)
	_streams.step_stone = _synth(0.042, func(t: float, d: float) -> float:
		var env := smoothstep(0.0, 0.003, t) * exp(-t * 78.0)
		return (_osc(520.0 - t * 2400.0, 0) * 0.44 + _soft_noise(rng, 0.45) * 0.26) * env)
	_streams.step_water = _synth(0.085, func(t: float, d: float) -> float:
		var env := smoothstep(0.0, 0.008, t) * exp(-t * 28.0)
		var drop := _osc(340.0 + t * 1600.0, 0) * 0.32
		return (drop + _soft_noise(rng, 0.42) * 0.36) * env)
	_streams.land_soft = _synth(0.095, func(t: float, d: float) -> float:
		var env := smoothstep(0.0, 0.006, t) * exp(-t * 32.0)
		var thump := _osc(140.0 - t * 820.0, 0) * 0.58
		return (thump + _soft_noise(rng, 0.15) * 0.24) * env)
	# Paw Prix countdown beep, start horn & ring-score chime.
	_streams.race_beep = _synth(0.18, func(t: float, d: float) -> float:
		return (_osc(660.0, 0) * 0.68 + _osc(1320.0, 1) * 0.22) * smoothstep(0.0, 0.01, t) * exp(-t * 16.0))
	_streams.race_go = _synth(0.52, func(t: float, d: float) -> float:
		var f := 784.0 if t < 0.14 else 1046.5
		var env := smoothstep(0.0, 0.015, t) * (1.0 - smoothstep(0.34, 0.52, t))
		return (_osc(f, 0) * 0.52 + _osc(f * 2.0, 1) * 0.28 + _osc(f * 3.0, 2) * 0.12) * env * 0.78)
	_streams.ring_score = _synth(0.38, func(t: float, d: float) -> float:
		var v := _bell(1046.5, t) * 0.45
		if t > 0.06:
			v += _bell(1568.0, t - 0.06) * 0.45
		return v)
	# The hidden critters' calls (see CritterSpots.CALLS): short and soft, pitched per animal.
	# Chirp: two quick rising peeps.
	_streams.chirp = _synth(0.32, func(t: float, d: float) -> float:
		var local := fmod(t, 0.16)
		var f := 2300.0 + 1500.0 * local / 0.16
		return _osc(f, 0) * smoothstep(0.0, 0.01, local) * (1.0 - smoothstep(0.07, 0.11, local)) * 0.42)
	# Squeak: one high wobbly eek.
	_streams.squeak = _synth(0.2, func(t: float, d: float) -> float:
		var f := 1700.0 + 500.0 * sin(PI * t / 0.2) + 90.0 * sin(t * 140.0)
		return (_osc(f, 0) * 0.5 + _osc(f * 2.0, 1) * 0.12) * smoothstep(0.0, 0.02, t) * (1.0 - smoothstep(0.12, 0.2, t)) * 0.6)
	# Ribbit: two buzzy croaks.
	_streams.ribbit = _synth(0.36, func(t: float, d: float) -> float:
		var local := fmod(t, 0.18)
		var f := 260.0 + 140.0 * local / 0.18
		var buzz := signf(_osc(f, 0)) * 0.22 + _osc(f * 2.0, 1) * 0.25
		return buzz * (0.6 + 0.4 * sin(TAU * 38.0 * t)) * smoothstep(0.0, 0.015, local) * (1.0 - smoothstep(0.1, 0.15, local)) * 0.7)
	# Hoot: a soft round "hoo-hoo" (owls; slowed right down for whales).
	_streams.hoot = _synth(0.7, func(t: float, d: float) -> float:
		var local := t if t < 0.3 else t - 0.34
		var f := 420.0 if t < 0.3 else 380.0
		var env := smoothstep(0.0, 0.06, local) * (1.0 - smoothstep(0.16, 0.3, local)) if local >= 0.0 else 0.0
		return (_osc(f, 0) * 0.6 + _osc(f * 2.0, 1) * 0.1) * env * 0.7)
	# Buzz: a little wing hum.
	_streams.buzz = _synth(0.45, func(t: float, d: float) -> float:
		var f := 220.0 + 30.0 * sin(t * 24.0)
		var v := signf(_osc(f, 0)) * 0.12 + _osc(f * 2.0, 1) * 0.18
		return v * sin(PI * t / 0.45) * 0.6)
	# Bubble: three rising bloops.
	_streams.bubble = _synth(0.42, func(t: float, d: float) -> float:
		var local := fmod(t, 0.14)
		return _osc(300.0 + 1100.0 * local / 0.14, 0) * exp(-local * 26.0) * 0.6)
	# Grunt: a friendly little snort.
	_streams.grunt = _synth(0.3, func(t: float, d: float) -> float:
		var f := 150.0 - 50.0 * t / 0.3
		return (_osc(f, 0) * 0.45 + _soft_noise(rng, 0.12) * 0.25) * (0.7 + 0.3 * sin(TAU * 30.0 * t)) * sin(PI * t / 0.3) * 0.8)
	# Shutter: a soft camera click-clack (a critter's photo).
	_streams.shutter = _synth(0.16, func(t: float, d: float) -> float:
		var a := exp(-t * 90.0) if t < 0.05 else exp(-(t - 0.09) * 90.0) * float(t > 0.09)
		return (_soft_noise(rng, 0.6) * 0.5 + _osc(2400.0, 0) * 0.2) * a * 0.7)
	# One marimba note, pitched up for the others (halves startup synthesis).
	var base_note := _synth(0.9, func(t: float, d: float) -> float: return _marimba(SCALE[0], t))
	for f in SCALE:
		_notes.append(base_note)


## A sine whose frequency may change over time: the phase is accumulated
## per sample (sin(TAU * f(t) * t) would chirp wildly as f changes). `slot`
## keeps separate oscillators in the same sound apart.
func _osc(f: float, slot: int) -> float:
	_phase[slot] = fmod(_phase[slot] + TAU * f / RATE, TAU)
	return sin(_phase[slot])


## White noise through a one-pole low-pass (softer, cosier hiss).
## `a` near 0 = darker, 1 = raw white noise.
func _soft_noise(rng: RandomNumberGenerator, a: float) -> float:
	_lp = lerpf(_lp, rng.randf() * 2.0 - 1.0, a)
	return _lp / sqrt(a)


func _bell(f: float, t: float) -> float:
	return (sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.76 * t) * exp(-t * 6.0)) * exp(-t * 5.0)


func _marimba(f: float, t: float) -> float:
	return (sin(TAU * f * t) * 0.8 + sin(TAU * f * 4.0 * t) * 0.25 * exp(-t * 25.0)) * exp(-t * 4.5) * minf(1.0, t * 400.0)


## Renders `gen(t, duration)` (returning -1..1) into a 16-bit mono WAV stream.
func _synth(duration: float, gen: Callable) -> AudioStreamWAV:
	var n := int(duration * RATE)
	_phase = [0.0, 0.0, 0.0, 0.0]
	_lp = 0.0
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var v := clampf(float(gen.call(t, duration)), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s

extends Node
## Autoload "Music": peaceful looping background music per island with smooth
## crossfades between tracks (and Day <-> Night variants when present).
##
## Tracks live in res://world/audio/music/<track_id>.ogg. To add music for a
## new island later, drop <island_id>.ogg (and optionally <island_id>_night.ogg)
## into that folder and call Music.play_island("<island_id>").
##
## Features:
## - Remembers per-track playback positions so brief trips away resume smoothly.
## - Optional shore/sea delay so dipping across an island edge doesn't restart tracks.
## - Smooth bus ducking (Music.duck()) so musical toys (MusicPath, DanceStage)
##   don't clash with full-volume island music.
## - Routed through a "Music" bus -> "Master", so Sfx.toggle_mute() mutes both.

const MUSIC_DIR := "res://world/audio/music/"
const BUS_NAME := "Music"
const DEFAULT_VOLUME_DB := -8.0
const SILENT_DB := -40.0

var current_track := ""

var _a: AudioStreamPlayer
var _b: AudioStreamPlayer
var _active: AudioStreamPlayer
var _tween: Tween
var _positions: Dictionary = {}

var _base_volume_db := DEFAULT_VOLUME_DB
var _duck_db := 0.0
var _duck_target := 0.0
var _duck_hold := 0.0
var _applied_bus_db := DEFAULT_VOLUME_DB

var _pending_track := ""
var _pending_fade := 2.0
var _pending_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus()
	_a = AudioStreamPlayer.new()
	_a.bus = BUS_NAME
	add_child(_a)
	_b = AudioStreamPlayer.new()
	_b.bus = BUS_NAME
	add_child(_b)
	_active = _a


func _exit_tree() -> void:
	if _tween:
		_tween.kill()
		_tween = null
	if _a:
		_a.stop()
		_a.stream = null
	if _b:
		_b.stop()
		_b.stream = null


func _ensure_bus() -> void:
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx == -1:
		idx = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_NAME)
		AudioServer.set_bus_send(idx, "Master")
	AudioServer.set_bus_volume_db(idx, _base_volume_db)
	_applied_bus_db = _base_volume_db


func _apply_bus_volume() -> void:
	var want := _base_volume_db + _duck_db
	if absf(want - _applied_bus_db) < 0.02:
		return
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, want)
		_applied_bus_db = want


func _process(delta: float) -> void:
	if _pending_timer > 0.0:
		_pending_timer -= delta
		if _pending_timer <= 0.0 and _pending_track != "":
			var tr := _pending_track
			var fd := _pending_fade
			_pending_track = ""
			play(tr, fd)

	if _duck_hold > 0.0:
		_duck_hold = maxf(0.0, _duck_hold - delta)
		if _duck_hold <= 0.0:
			_duck_target = 0.0

	if _duck_db != _duck_target:
		var rate := 16.0 if _duck_target < _duck_db else 1.8
		_duck_db = lerpf(_duck_db, _duck_target, 1.0 - exp(-delta * rate))
		if absf(_duck_db - _duck_target) < 0.05:
			_duck_db = _duck_target
		_apply_bus_volume()


func set_volume_db(db: float) -> void:
	_base_volume_db = db
	_apply_bus_volume()


## Temporarily softens background music (e.g. while playing MusicPath or DanceStage).
func duck(db := -10.0, hold := 1.8) -> void:
	_duck_target = minf(_duck_target, db)
	_duck_hold = maxf(_duck_hold, hold)


func has_track(track_id: String) -> bool:
	return ResourceLoader.exists(MUSIC_DIR + track_id + ".ogg")


func list_tracks() -> PackedStringArray:
	var out: Array[String] = []
	var files: PackedStringArray = ResourceLoader.list_directory(MUSIC_DIR)
	for f in files:
		if f.ends_with(".ogg"):
			out.append(f.get_basename())
	out.sort()
	return PackedStringArray(out)


func play_island(island_id: String, is_night := false, fade := 2.0, delay := 0.0) -> void:
	var target := ""
	if is_night and has_track(island_id + "_night"):
		target = island_id + "_night"
	elif has_track(island_id):
		target = island_id
	else:
		return

	if target == current_track and _active and _active.playing:
		_pending_track = ""
		_pending_timer = 0.0
		return

	if delay > 0.0:
		_pending_track = target
		_pending_fade = fade
		_pending_timer = delay
		return

	_pending_track = ""
	_pending_timer = 0.0
	play(target, fade)


func play(track_id: String, fade := 1.8) -> void:
	_pending_track = ""
	_pending_timer = 0.0
	if track_id == current_track and _active and _active.playing:
		return
	var path := MUSIC_DIR + track_id + ".ogg"
	if not ResourceLoader.exists(path):
		push_warning("Music track not found: %s" % path)
		return
	var stream := ResourceLoader.load(path) as AudioStream
	if stream == null:
		push_warning("Music track failed to load: %s" % path)
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true

	var outgoing := _active
	if current_track != "" and outgoing and outgoing.playing:
		_positions[current_track] = outgoing.get_playback_position()

	var incoming := _b if _active == _a else _a
	_active = incoming
	current_track = track_id

	if _tween:
		_tween.kill()
		_tween = null

	incoming.stream = stream
	var length := stream.get_length()
	var from_pos := fmod(float(_positions.get(track_id, 0.0)), length) if length > 0.0 else 0.0

	if fade <= 0.05:
		outgoing.stop()
		incoming.volume_db = 0.0
		incoming.play(from_pos)
		return

	incoming.volume_db = SILENT_DB
	incoming.play(from_pos)
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(incoming, "volume_db", 0.0, fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if outgoing.playing:
		_tween.tween_property(outgoing, "volume_db", SILENT_DB, fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween.chain().tween_callback(outgoing.stop)


func stop(fade := 1.5) -> void:
	_pending_track = ""
	_pending_timer = 0.0
	if current_track != "" and _active and _active.playing:
		_positions[current_track] = _active.get_playback_position()
	current_track = ""
	if _tween:
		_tween.kill()
		_tween = null
	if fade <= 0.05:
		_a.stop()
		_b.stop()
		return
	_tween = create_tween().set_parallel(true)
	if _a.playing:
		_tween.tween_property(_a, "volume_db", SILENT_DB, fade)
	if _b.playing:
		_tween.tween_property(_b, "volume_db", SILENT_DB, fade)
	_tween.chain().tween_callback(func() -> void:
		_a.stop()
		_b.stop())

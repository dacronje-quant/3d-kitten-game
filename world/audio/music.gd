extends Node
## Autoload "Music": peaceful looping background music per island with smooth
## crossfades between tracks (and Day <-> Night variants when present).
##
## Tracks live in res://world/audio/music/<track_id>.ogg. To add music for a
## new island later, drop <island_id>.ogg (and optionally <island_id>_night.ogg)
## into that folder and call Music.play_island("<island_id>").
##
## Routed through a "Music" bus -> "Master", so Sfx.toggle_mute() mutes both
## sound effects and background music together.

const MUSIC_DIR := "res://world/audio/music/"
const BUS_NAME := "Music"
const DEFAULT_VOLUME_DB := -8.0
const SILENT_DB := -40.0

var current_track := ""

var _a: AudioStreamPlayer
var _b: AudioStreamPlayer
var _active: AudioStreamPlayer
var _tween: Tween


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


func _ensure_bus() -> void:
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx == -1:
		idx = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_NAME)
		AudioServer.set_bus_send(idx, "Master")
		AudioServer.set_bus_volume_db(idx, DEFAULT_VOLUME_DB)


func set_volume_db(db: float) -> void:
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, db)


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


func play_island(island_id: String, is_night := false, fade := 2.0) -> void:
	if is_night and has_track(island_id + "_night"):
		play(island_id + "_night", fade)
	elif has_track(island_id):
		play(island_id, fade)


func play(track_id: String, fade := 1.8) -> void:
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
	var incoming := _b if _active == _a else _a
	_active = incoming
	current_track = track_id

	if _tween:
		_tween.kill()
		_tween = null

	incoming.stream = stream
	if fade <= 0.05:
		outgoing.stop()
		incoming.volume_db = 0.0
		incoming.play()
		return

	incoming.volume_db = SILENT_DB
	incoming.play()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(incoming, "volume_db", 0.0, fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if outgoing.playing:
		_tween.tween_property(outgoing, "volume_db", SILENT_DB, fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween.chain().tween_callback(outgoing.stop)


func stop(fade := 1.5) -> void:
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

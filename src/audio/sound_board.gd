class_name SoundBoard
extends Node
## Sound effects, 3D one-shots and the music playlist. Files and volumes come
## from assets/data/factory_sounds.json; the files themselves are built by
## tools/audio/make_sounds.py and make_music.py.
##
## Usage: [code]sound.play("bauen")[/code] (2D) or
## [code]sound.play_at("stanzen", pos)[/code] (in the room). Volumes per bus
## (Effekte, Umgebung, Musik, Oberflaeche) come from GameSettings.

const DATA_PATH := "res://assets/data/factory_sounds.json"
const POOL_2D := 8
const POOL_3D := 10

var settings: GameSettings
var data: Dictionary = {}
var _defs: Dictionary = {}
var _streams: Dictionary = {}      ## event -> Array[AudioStream]
var _last: Dictionary = {}         ## event -> msec of the last play
var _players: Array[AudioStreamPlayer] = []
var _players_3d: Array[AudioStreamPlayer3D] = []
var _next := 0
var _next_3d := 0
var _music: AudioStreamPlayer
var _tracks: Array[AudioStream] = []
var _order: Array[int] = []
var _music_wait := -1.0            ## seconds until the next track; < 0 while one plays
var _rng := RandomNumberGenerator.new()


## Loads the sounds. [param s] supplies the volumes.
func setup(s: GameSettings) -> void:
	settings = s
	_rng.seed = 11
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if typeof(d) != TYPE_DICTIONARY:
		push_warning("Sounddaten fehlen: " + DATA_PATH)
		return
	data = d
	ensure_buses(data.get("buses", []))
	_defs = data.get("effects", {})
	for ev: String in _defs:
		var list: Array[AudioStream] = []
		for f: String in _defs[ev].get("files", []):
			var st := load_stream(f, false)
			if st:
				list.append(st)
		_streams[ev] = list
	for i in POOL_2D:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	for i in POOL_3D:
		var p3 := AudioStreamPlayer3D.new()
		_tune_3d(p3)
		add_child(p3)
		_players_3d.append(p3)
	var md: Dictionary = data.get("music", {})
	for f: String in md.get("tracks", []):
		var st := load_stream(f, false)
		if st:
			_tracks.append(st)
	_music = AudioStreamPlayer.new()
	_music.bus = "Musik"
	_music.volume_db = float(md.get("vol_db", -6.0))
	_music.finished.connect(_on_track_finished)
	add_child(_music)
	_music_wait = float(md.get("first_delay_s", 2.0))
	apply_volumes()


## Path under the audio root -> stream (loops set to repeat), or null.
func load_stream(rel: String, loop: bool) -> AudioStream:
	var path := String(data.get("root", "res://assets/audio/")) + rel
	if not ResourceLoader.exists(path):
		push_warning("Sounddatei fehlt: " + path)
		return null
	var st: AudioStream = load(path)
	if loop and st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	return st


## Creates the named buses (sending to Master) if they do not exist yet.
static func ensure_buses(names: Array) -> void:
	for n: String in names:
		if AudioServer.get_bus_index(n) >= 0:
			continue
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, n)
		AudioServer.set_bus_send(idx, "Master")


## Shared 3D settings: audible across a hall, quiet beyond max_distance.
func _tune_3d(p: AudioStreamPlayer3D) -> void:
	var amb: Dictionary = data.get("ambience", {})
	p.unit_size = float(amb.get("unit_size", 9.0))
	p.max_distance = float(amb.get("max_distance_m", 90.0))
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.attenuation_filter_cutoff_hz = 9000.0
	p.attenuation_filter_db = -12.0
	p.panning_strength = 0.8
	p.bus = "Umgebung"


## True and remembers the time when [param event] may play now.
func _ready_to_play(event: String) -> bool:
	if not _streams.has(event) or (_streams[event] as Array).is_empty():
		return false
	var now := Time.get_ticks_msec()
	var gap := int(float(_defs[event].get("min_interval_s", 0.0)) * 1000.0)
	if now - int(_last.get(event, -100000)) < gap:
		return false
	_last[event] = now
	return true


func _pick(event: String) -> AudioStream:
	var list: Array = _streams[event]
	return list[_rng.randi_range(0, list.size() - 1)]


func _pitch(event: String) -> float:
	var p := float(_defs[event].get("pitch", 0.0))
	return 1.0 + _rng.randf_range(-p, p)


## Plays [param event] (not positioned) unless it played less than its
## min_interval_s ago.
func play(event: String) -> void:
	if not is_inside_tree() or not _ready_to_play(event):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _pick(event)
	p.bus = String(_defs[event].get("bus", "Effekte"))
	p.volume_db = float(_defs[event].get("vol_db", 0.0))
	p.pitch_scale = _pitch(event)
	p.play()


## Plays [param event] at a place in the factory (heard from the camera).
func play_at(event: String, pos: Vector3, extra_db: float = 0.0) -> void:
	if not is_inside_tree() or not _ready_to_play(event):
		return
	var p := _players_3d[_next_3d]
	_next_3d = (_next_3d + 1) % _players_3d.size()
	p.position = pos
	p.stream = _pick(event)
	p.bus = String(_defs[event].get("bus", "Umgebung"))
	p.volume_db = float(_defs[event].get("vol_db", 0.0)) + extra_db
	p.pitch_scale = _pitch(event)
	p.play()


func _process(delta: float) -> void:
	if _music_wait < 0.0 or _tracks.is_empty():
		return
	_music_wait -= delta
	if _music_wait <= 0.0:
		_music_wait = -1.0
		_play_next_track()


func _play_next_track() -> void:
	if _order.is_empty():
		for i in _tracks.size():
			_order.append(i)
		_order.shuffle()
	_music.stream = _tracks[_order.pop_front()]
	_music.play()


func _on_track_finished() -> void:
	var ps: Array = data.get("music", {}).get("pause_s", [15, 40])
	_music_wait = _rng.randf_range(float(ps[0]), float(ps[-1]))


## The track playing now (file name without folder), or "" in a pause.
func current_track() -> String:
	if _music == null or not _music.playing or _music.stream == null:
		return ""
	return _music.stream.resource_path.get_file().get_basename()


## Applies the volume sliders to the buses.
func apply_volumes() -> void:
	if settings == null:
		return
	_set_bus("Master", settings.master)
	_set_bus("Effekte", settings.effects)
	_set_bus("Umgebung", settings.ambience)
	_set_bus("Musik", settings.music)
	_set_bus("Oberflaeche", settings.ui)


static func _set_bus(bus: String, v: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(idx, v <= 0.0)

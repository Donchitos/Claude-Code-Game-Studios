class_name SoundBoard
extends Node
## Sound effects (build, demolish, alarm, delivery, click) and calm
## background music. There are no audio files yet: every sound is made from
## the numbers in assets/data/factory_sounds.json when the game starts, so
## real recordings can replace them later without touching the callers.
##
## Usage: [code]sound.play("bauen")[/code]; volumes come from GameSettings.

const DATA_PATH := "res://assets/data/factory_sounds.json"
const POOL := 6

var settings: GameSettings
var _defs: Dictionary = {}
var _streams: Dictionary = {}      ## event -> AudioStreamWAV
var _last: Dictionary = {}         ## event -> msec of the last play
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _music_def: Dictionary = {}
var _music_task := -1


## Builds the sounds. [param s] supplies the volumes.
func setup(s: GameSettings) -> void:
	settings = s
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("Sounddaten fehlen: " + DATA_PATH)
		return
	var rate := int(data.get("mix_rate", 22050))
	_defs = data.get("effects", {})
	for ev: String in _defs:
		_streams[ev] = to_wav(synth_effect(_defs[ev], rate), rate, false)
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music_def = data.get("music", {})
	_music = AudioStreamPlayer.new()
	add_child(_music)
	# The music loop takes a second to compute: do it on a worker thread.
	if not _music_def.is_empty():
		var def := _music_def.duplicate(true)
		_music_task = WorkerThreadPool.add_task(func() -> void:
			var mrate := int(def.get("mix_rate", 16000))
			var wav := to_wav(synth_music(def, mrate), mrate, true)
			_start_music.call_deferred(wav))


func _exit_tree() -> void:
	if _music_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_music_task)
		_music_task = -1


func _start_music(wav: AudioStreamWAV) -> void:
	if not is_instance_valid(_music):
		return
	_music.stream = wav
	apply_volumes()
	_music.play()


## Plays [param event] unless it played less than its min_interval_s ago.
func play(event: String) -> void:
	if not _streams.has(event) or settings == null or settings.effects <= 0.0:
		return
	var now := Time.get_ticks_msec()
	var gap := int(float(_defs[event].get("min_interval_s", 0.0)) * 1000.0)
	if now - int(_last.get(event, -100000)) < gap:
		return
	_last[event] = now
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[event]
	p.volume_db = linear_to_db(settings.effects)
	p.play()


## Applies the music volume after a settings change.
func apply_volumes() -> void:
	if _music == null or settings == null:
		return
	_music.volume_db = linear_to_db(maxf(settings.music, 0.0001))
	_music.stream_paused = settings.music <= 0.0


## Samples (-1..1) of one effect: notes one after another, or a glide from
## the first to the last note; exponential decay per note.
static func synth_effect(def: Dictionary, rate: int) -> PackedFloat32Array:
	var dur := float(def.get("dur", 0.2))
	var notes: Array = def.get("notes", [440.0])
	var glide := bool(def.get("glide", false))
	var vol := float(def.get("vol", 0.5))
	var decay := float(def.get("decay", 8.0))
	var wave := String(def.get("wave", "sine"))
	var n := int(dur * rate)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var seg := maxi(1, n / maxi(1, notes.size())) if not glide else n
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var noise_hold := 0.0
	for i in n:
		var t := float(i) / rate
		var f: float
		var local_t: float
		if glide:
			f = lerpf(float(notes[0]), float(notes[-1]), float(i) / n)
			local_t = t
		else:
			var k := mini(i / seg, notes.size() - 1)
			f = float(notes[k])
			local_t = float(i - k * seg) / rate
		phase += TAU * f / rate
		var s: float
		match wave:
			"square":
				s = 1.0 if sin(phase) >= 0.0 else -1.0
			"noise":
				# Noise held for one period of f: lower f sounds duller.
				if fmod(phase, TAU) < TAU * f / rate:
					noise_hold = rng.randf_range(-1.0, 1.0)
				s = noise_hold
			_:
				s = sin(phase)
		var env := exp(-decay * local_t) * minf(1.0, local_t * 400.0)
		out[i] = s * env * vol
	# Short fade at the end against clicks.
	var tail := mini(n, int(0.01 * rate))
	for i in tail:
		out[n - 1 - i] *= float(i) / tail
	return out


## Samples of the music loop: soft chords with a slow swell, each chord
## fading into the next. Length = chords × chord_s, loops seamlessly.
static func synth_music(def: Dictionary, rate: int) -> PackedFloat32Array:
	var chords: Array = def.get("chords", [])
	var chord_s := float(def.get("chord_s", 6.0))
	var vol := float(def.get("vol", 0.15))
	var per := int(chord_s * rate)
	var out := PackedFloat32Array()
	out.resize(per * chords.size())
	for c in chords.size():
		var tones: Array = chords[c]
		for i in per:
			var t := float(i) / rate
			var swell := sin(PI * float(i) / per)   # 0 -> 1 -> 0 over the chord
			var s := 0.0
			for f: float in tones:
				s += sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)
			out[c * per + i] = s / (tones.size() * 1.3) * swell * vol
	return out


## 16-bit mono WAV stream from samples (-1..1).
static func to_wav(samples: PackedFloat32Array, rate: int, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w

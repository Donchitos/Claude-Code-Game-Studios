class_name FactoryAmbience
extends Node3D
## The sound of the running factory, heard from the camera: each working
## machine near the view hums with its profile loop and plays its cycle sound
## when a work cycle ends; belts rattle, forklifts whine and beep, docked
## lorries and trains arrive now and then; a hall tone and the wind lie
## under it all. Only the [code]voices[/code] nearest machines sound at once.
## Settings in the "profiles", "machine_profile" and "ambience" blocks of
## assets/data/factory_sounds.json.

const CELL := VisualFactory.CELL
const SCAN_S := 0.25
const FADE_S := 0.6

var world: WorldSim
var rig: CameraRig
var board: SoundBoard
var _amb: Dictionary = {}
var _profiles: Dictionary = {}
var _loops: Dictionary = {}            ## loop path -> AudioStream
var _listener: AudioListener3D
var _voices: Dictionary = {}           ## machine key -> AudioStreamPlayer3D
var _fading: Array[AudioStreamPlayer3D] = []
var _free: Array[AudioStreamPlayer3D] = []
var _progress: Dictionary = {}         ## machine key -> last progress
var _worked: Dictionary = {}           ## machine key -> clock when it last worked
var _clock := 0.0
var _fork_state: Dictionary = {}       ## forklift key -> last State
var _fork_voices: Array[AudioStreamPlayer3D] = []
var _belt: AudioStreamPlayer3D
var _hall: AudioStreamPlayer
var _outside: AudioStreamPlayer
var _dock_t: Dictionary = {}           ## dock key -> seconds until its next arrival sound
var _scan_t := 0.0
var _rng := RandomNumberGenerator.new()
## What sounds right now (for tests and /debugstats): machine keys, belts heard.
var heard_machines: Array[String] = []
var heard_belts := 0


func setup(w: WorldSim, r: CameraRig, b: SoundBoard) -> void:
	world = w
	rig = r
	board = b
	_rng.seed = 5
	_amb = b.data.get("ambience", {})
	_profiles = b.data.get("profiles", {})
	_listener = AudioListener3D.new()
	add_child(_listener)
	_listener.make_current()
	_belt = _new_3d(_loop(String(_amb.get("belt", {}).get("loop", ""))))
	for i in int(_amb.get("forklift", {}).get("voices", 2)):
		_fork_voices.append(_new_3d(_loop(String(_amb.get("forklift", {}).get("loop", "")))))
	_hall = _new_2d(String(_amb.get("hall", {}).get("loop", "")))
	_outside = _new_2d(String(_amb.get("outside", {}).get("loop", "")))


## Name of the sound profile of machine [param def_id] (data: machine_profile).
static func profile_for(def_id: String, sector: String, data: Dictionary) -> String:
	var mp: Dictionary = data.get("machine_profile", {})
	var by_id: Dictionary = mp.get("machines", {})
	if by_id.has(def_id):
		return String(by_id[def_id])
	return String(mp.get("by_sector", {}).get(sector, "motor"))


func _loop(rel: String) -> AudioStream:
	if rel.is_empty():
		return null
	if not _loops.has(rel):
		_loops[rel] = board.load_stream(rel, true)
	return _loops[rel]


func _new_3d(stream: AudioStream) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	board._tune_3d(p)
	p.stream = stream
	p.volume_db = -80.0
	add_child(p)
	return p


func _new_2d(rel: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _loop(rel)
	p.bus = "Umgebung"
	p.volume_db = -80.0
	add_child(p)
	if p.stream and p.is_inside_tree():
		p.play()
	return p


func _process(delta: float) -> void:
	if world == null or rig == null:
		return
	_place_listener()
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = SCAN_S
		scan(SCAN_S)
	_fade(delta)


## AudioStreamPlayer nodes start playing once they are in the tree.
func _ready() -> void:
	for p: AudioStreamPlayer in [_hall, _outside]:
		if p and p.stream and not p.playing:
			p.play()


## The listener hangs above the point the camera looks at: closer when
## zoomed in, so nearby machines get louder; turned like the camera.
func _place_listener() -> void:
	var up := rig.distance * float(_amb.get("listener_height", 0.35))
	_listener.transform = Transform3D(Basis(Vector3.UP, rig.yaw), rig.position + Vector3.UP * up)


## World position of machine [param m] on floor [param f] of plot [param p].
func machine_pos(p: FactoryPlot, f: int, m: SimMachine) -> Vector3:
	var fh := PlotView.floor_height(world.reg)
	return Vector3((p.origin.x + m.origin.x + m.size.x * 0.5) * CELL, f * fh + 1.5, (p.origin.y + m.origin.y + m.size.y * 0.5) * CELL)


## One look at the factory: which machines, belts, forklifts and docks sound.
func scan(dt: float) -> void:
	_clock += dt
	var linger := float(_amb.get("linger_s", 3.0))
	var focus := rig.position
	var radius := float(_amb.get("radius_m", 60.0))
	var fh := PlotView.floor_height(world.reg)
	var cands: Array = []        ## [dist, key, pos, profile, machine]
	var belt_sum := Vector3.ZERO
	var belt_n := 0
	var belt_r := float(_amb.get("belt", {}).get("radius_m", 22.0))
	var forks: Array = []        ## [dist, key, pos, forklift]
	var running := 0
	for p: FactoryPlot in world.plots:
		if p.edit_mode:
			continue
		for f in p.floors.size():
			var sim: FactorySim = p.floors[f]
			var base := Vector3(p.origin.x * CELL, f * fh, p.origin.y * CELL)
			for m: SimMachine in sim.machines.values():
				var mkey := "%d|%d|%d" % [p.id, f, m.id]
				if m.state == SimMachine.State.WORKING:
					_worked[mkey] = _clock
				# Short waits between cycles keep the machine humming.
				if _clock - float(_worked.get(mkey, -1000.0)) > linger:
					continue
				running += 1
				var pos := machine_pos(p, f, m)
				var d := pos.distance_to(focus)
				if d > radius:
					continue
				var def: Dictionary = world.reg.machines.get(m.def_id, {})
				var prof := profile_for(m.def_id, String(def.get("sector", "")), board.data)
				cands.append([d, mkey, pos, prof, m])
			for b: SimBelt in sim.belts.values():
				if b.items.is_empty():
					continue
				var bp := base + Vector3((b.cell.x + 0.5) * CELL, 0.6, (b.cell.y + 0.5) * CELL)
				if bp.distance_to(focus) <= belt_r:
					belt_sum += bp
					belt_n += 1
			for fl: SimForklift in sim.warehouse.forklifts:
				var t := fl.progress if fl.moving else 0.0
				var c := Vector2(fl.cell).lerp(Vector2(fl.next), t)
				var fp := base + Vector3((c.x + 0.5) * CELL, 0.8, (c.y + 0.5) * CELL)
				forks.append([fp.distance_to(focus), "%d|%d|%d" % [p.id, f, fl.id], fp, fl])
			if f == 0:
				_docks(p, sim, focus, radius, dt)
	cands.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	cands = cands.slice(0, int(_amb.get("voices", 10)))
	_update_machines(cands)
	heard_belts = belt_n
	_update_belts(belt_sum, belt_n)
	forks.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_update_forklifts(forks, radius)
	_update_beds(running)


func _update_machines(cands: Array) -> void:
	var keep: Dictionary = {}
	heard_machines.clear()
	for c: Array in cands:
		var key: String = c[1]
		keep[key] = true
		heard_machines.append(key)
		var prof: Dictionary = _profiles.get(c[3], {})
		var v: AudioStreamPlayer3D = _voices.get(key)
		if v == null:
			v = _free.pop_back() if not _free.is_empty() else _new_3d(null)
			_fading.erase(v)
			v.stream = _loop(String(prof.get("loop", "")))
			v.pitch_scale = 0.94 + float(absi(hash(key)) % 13) * 0.01
			v.set_meta("target_db", float(prof.get("vol_db", -6.0)))
			v.volume_db = -40.0
			v.position = c[2]
			if v.stream and v.is_inside_tree():
				v.play(_rng.randf_range(0.0, v.stream.get_length()))
			_voices[key] = v
		v.set_meta("target_db", float(prof.get("vol_db", -6.0)))
		# End of a work cycle: progress fell back.
		var m: SimMachine = c[4]
		var last := float(_progress.get(key, m.progress))
		if m.progress + 0.05 < last:
			var cyc := String(prof.get("cycle", ""))
			if not cyc.is_empty():
				board.play_at(cyc, c[2])
		_progress[key] = m.progress
	for key: String in _voices.keys():
		if not keep.has(key):
			var v: AudioStreamPlayer3D = _voices[key]
			v.set_meta("target_db", -60.0)
			_fading.append(v)
			_voices.erase(key)
			_progress.erase(key)


func _update_belts(sum: Vector3, n: int) -> void:
	if _belt.stream == null:
		return
	var bd: Dictionary = _amb.get("belt", {})
	if n == 0:
		_belt.set_meta("target_db", -60.0)
		return
	_belt.position = sum / n
	var share := clampf(float(n) / float(bd.get("full_at", 14)), 0.15, 1.0)
	_belt.set_meta("target_db", float(bd.get("vol_db", -10.0)) + linear_to_db(share))
	if not _belt.playing and _belt.is_inside_tree():
		_belt.play(_rng.randf_range(0.0, _belt.stream.get_length()))


func _update_forklifts(forks: Array, radius: float) -> void:
	var fd: Dictionary = _amb.get("forklift", {})
	for i in _fork_voices.size():
		var v := _fork_voices[i]
		if v.stream == null:
			continue
		if i < forks.size() and float(forks[i][0]) <= radius and (forks[i][3] as SimForklift).moving:
			v.position = forks[i][2]
			v.set_meta("target_db", float(fd.get("vol_db", -10.0)))
			if not v.playing and v.is_inside_tree():
				v.play(_rng.randf_range(0.0, v.stream.get_length()))
		else:
			v.set_meta("target_db", -60.0)
	for e: Array in forks:
		var fl: SimForklift = e[3]
		var key: String = e[1]
		var was: int = int(_fork_state.get(key, fl.state))
		_fork_state[key] = fl.state
		if was == fl.state or float(e[0]) > radius:
			continue
		if fl.state == SimForklift.State.PICKING or fl.state == SimForklift.State.DROPPING:
			board.play_at(String(fd.get("lift", "")), e[2])
		elif was == SimForklift.State.PICKING:
			board.play_at(String(fd.get("reverse", "")), e[2])


func _docks(p: FactoryPlot, sim: FactorySim, focus: Vector3, radius: float, dt: float) -> void:
	var dd: Dictionary = _amb.get("dock", {})
	var every: Array = dd.get("every_s", [25, 60])
	for d: SimDock in sim.docks.values():
		if d.vertical or d.is_spawnbox:
			continue
		var key := "%d|%d" % [p.id, d.id]
		var c := Vector2.ZERO
		for cell: Vector2i in d.cells:
			c += Vector2(cell)
		c /= maxf(1.0, d.cells.size())
		var pos := Vector3((p.origin.x + c.x + 0.5) * CELL, 1.0, (p.origin.y + c.y + 0.5) * CELL)
		if pos.distance_to(focus) > radius:
			continue
		var busy := d.meter.per_minute(sim.time) > 0.0 or d.pallet_meter.per_minute(sim.time) > 0.0
		if not busy:
			continue
		var t := float(_dock_t.get(key, _rng.randf_range(3.0, float(every[0]))))
		t -= dt
		if t <= 0.0:
			var ev := String(dd.get("train" if d.def_id.contains("zug") or d.cells.size() > 2 else "truck", ""))
			board.play_at(ev, pos)
			t = _rng.randf_range(float(every[0]), float(every[-1]))
		_dock_t[key] = t


## Hall tone: louder while machines run. Wind: louder when zoomed out.
func _update_beds(running: int) -> void:
	var hd: Dictionary = _amb.get("hall", {})
	_hall.set_meta("target_db", float(hd.get("vol_db", -16.0)) if running > 0 else float(hd.get("idle_vol_db", -30.0)))
	var od: Dictionary = _amb.get("outside", {})
	var far := clampf((rig.distance - 30.0) / 100.0, 0.0, 1.0)
	_outside.set_meta("target_db", lerpf(float(od.get("vol_db", -20.0)), float(od.get("far_vol_db", -12.0)), far))


## Moves every player's volume toward its target; parks silent machine voices.
func _fade(delta: float) -> void:
	var step := 40.0 * delta / FADE_S
	var all: Array = _voices.values() + _fading + _fork_voices + [_belt, _hall, _outside]
	for v: Node in all:
		if not v.has_meta("target_db"):
			continue
		var target := float(v.get_meta("target_db"))
		var cur: float = v.volume_db
		v.volume_db = move_toward(cur, target, step)
	for v: AudioStreamPlayer3D in _fading.duplicate():
		if v.volume_db <= -59.0:
			v.stop()
			_fading.erase(v)
			_free.append(v)

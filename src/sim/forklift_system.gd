class_name ForkliftSystem
extends RefCounted
## Warehouse logistics of one plot: forklifts drive on the player's track
## network and move pallets between stations next to the tracks.
##
## Stations (anything with a cell beside a track):
## - sources: entry docks delivering pallets with no belt, palletizers and
##   liquid palletizers with no outgoing belt, racks (stored pallets)
## - sinks: exit docks, unpackers, liquid unpackers, racks (free places)
## Every forklift is set by the player: where it picks up (an entry dock, a
## palletizer, or the racks) and where it brings the pallet (an exit dock,
## an unpacker, or the racks). Without a setting it does nothing. "The racks"
## means the nearest rack with a pallet or with room.
##
## Traffic: tracks are two-way. A forklift may not enter a cell where another
## moving forklift drives the same way or crosses it; oncoming traffic passes.
## A forklift that waits too long looks for another way, or, at a crossing,
## goes first if it has the lower id. Forklifts that load, unload or wait
## for work pull aside and block nobody.

## The plot this system belongs to (held weakly: the plot owns this system).
var sim: FactorySim:
	get:
		return _sim_ref.get_ref() as FactorySim
var _sim_ref: WeakRef
var forklifts: Array[SimForklift] = []
var access: Dictionary = {}       ## station key -> Array[Vector2i] adjacent track cells
var in_meter: RateMeter           ## pallets taken from non-rack sources
var out_meter: RateMeter          ## pallets handed to non-rack sinks
var _dock_res: Dictionary = {}    ## sink key -> pallets promised

## Pickup/target setting meaning "the racks": nearest rack with a pallet,
## or nearest rack with room.
const RACKS := "racks"
var _speed := 1.5
var _handle := 1.5
var _reroute := 2.5
var _assign_every := 0.5
var _dock_res_max := 2


func _init(p_sim: FactorySim, window: float, now: float) -> void:
	_sim_ref = weakref(p_sim)
	in_meter = RateMeter.new(window, now)
	out_meter = RateMeter.new(window, now)
	var fl: Dictionary = sim.reg.logistics.get("stapler", {})
	_speed = float(fl.get("speed_cells_per_s", 1.5))
	_handle = float(fl.get("handle_time_s", 1.5))
	_reroute = float(sim.reg.bal("warehouse", "reroute_after_s", 2.5))
	_assign_every = float(sim.reg.bal("warehouse", "assign_interval_s", 0.5))
	_dock_res_max = int(sim.reg.bal("warehouse", "dock_reservations", 2))


## Recomputes which stations touch which track cells. Drops forklifts whose
## cell is no longer a track and cancels jobs whose stations are gone.
func rebuild() -> void:
	access.clear()
	for d: SimDock in sim.docks.values():
		_add_access("dock:%d" % d.id, d.cells)
	for cv: SimConverter in sim.converters.values():
		_add_access("conv:%d" % cv.id, [cv.cell])
	for r: SimRack in sim.racks.values():
		_add_access("rack:%d" % r.id, r.cells())
	var pickups := pickup_places()
	var targets := target_places()
	for f: SimForklift in forklifts.duplicate():
		if not sim.tracks.has(f.cell):
			forklifts.erase(f)
			continue
		if not f.src_key.is_empty() and not pickups.has(f.src_key) and not _exists(f.src_key):
			f.src_key = ""
		if not f.dst_key.is_empty() and not targets.has(f.dst_key) and not _exists(f.dst_key):
			f.dst_key = ""
		if f.moving and not sim.tracks.has(f.next):
			f.moving = false
			f.progress = 0.0
		if not f.job.is_empty() and (not access.has(f.job["dst"]) or (f.state <= SimForklift.State.PICKING and not access.has(f.job["src"]))):
			_cancel(f)
		elif not f.path.is_empty():
			f.path = _path(f.cell, f.path.back(), {})
	_recount_reservations()


## True while the dock or converter behind [param key] still stands (it
## may just have lost its track for a moment while editing).
func _exists(key: String) -> bool:
	if key == RACKS:
		return true
	var parts := key.split(":")
	if parts[0] == "dock":
		return sim.docks.has(int(parts[1]))
	if parts[0] == "conv":
		return sim.converters.has(int(parts[1]))
	return false


func _add_access(key: String, cells: Array) -> void:
	var out: Array[Vector2i] = []
	for c: Vector2i in cells:
		for d in FactorySim.DIRS:
			var n: Vector2i = c + d
			if sim.tracks.has(n) and not cells.has(n) and not out.has(n):
				out.append(n)
	if not out.is_empty():
		access[key] = out


func forklift_at(c: Vector2i) -> SimForklift:
	for f in forklifts:
		if f.cell == c:
			return f
	return null


func add(id: int, c: Vector2i, now: float) -> SimForklift:
	var f := SimForklift.new(id, c, float(sim.reg.bal("stats_window_s", "", 60.0)), now)
	forklifts.append(f)
	return f


func remove(f: SimForklift) -> void:
	_cancel(f)
	forklifts.erase(f)


## Advances all forklifts by [param dt].
func step(dt: float, now: float) -> void:
	for f in forklifts:
		if f.state != SimForklift.State.IDLE:
			f.busy_meter.add(now, dt)
		match f.state:
			SimForklift.State.IDLE:
				f.assign_t -= dt
				if f.assign_t <= 0.0:
					f.assign_t = _assign_every
					_assign(f)
			SimForklift.State.TO_PICK, SimForklift.State.TO_DROP:
				_drive(f, dt)
				if not f.moving and f.path.is_empty():
					f.state = SimForklift.State.PICKING if f.state == SimForklift.State.TO_PICK else SimForklift.State.DROPPING
					f.timer = _handle
			SimForklift.State.PICKING:
				f.timer -= dt
				if f.timer <= 0.0:
					_pick(f, now)
			SimForklift.State.DROPPING:
				f.timer -= dt
				if f.timer <= 0.0:
					_drop(f, now)


# --- jobs -------------------------------------------------------------------

## Starts the forklift's next trip when its pickup place has a pallet and
## its target takes one. Forklifts only do the trip the player set.
func _assign(f: SimForklift) -> void:
	f.waiting_for = ""
	if not f.cargo.is_empty():
		# Still carrying a pallet after its trip changed: bring it to the
		# (new) target first, nothing gets lost.
		f.job = {"src": "", "dst": "", "pick": f.cell, "drop": f.cell}
		_redirect(f)
		if f.state == SimForklift.State.IDLE:
			f.job = {}
			f.waiting_for = "auftrag" if f.dst_key.is_empty() else "ziel"
		return
	if f.src_key.is_empty() or f.dst_key.is_empty():
		f.waiting_for = "auftrag"
		return
	var from_me := _distances(f.cell)
	var pick_key := ""
	var item := {}
	var pick := Vector2i(-9999, -9999)
	if f.src_key == RACKS:
		# Nearest rack holding a pallet that the target takes.
		var best := INF
		for key: String in access:
			if not key.begins_with("rack:"):
				continue
			var r: SimRack = sim.racks[int(key.split(":")[1])]
			var idx := r.first_unreserved()
			if idx < 0 or not _target_takes(f.dst_key, r.items[idx]):
				continue
			var c := _nearest(access[key], from_me)
			if c.x != -9999 and float(from_me[c]) < best:
				best = float(from_me[c])
				pick_key = key
				pick = c
				item = r.items[idx]
	elif access.has(f.src_key):
		item = _source_item(f.src_key)
		pick_key = f.src_key
		pick = _nearest(access[f.src_key], from_me)
	else:
		f.waiting_for = "abholort"
		return
	if item.is_empty() or pick.x == -9999:
		f.waiting_for = "palette"
		return
	var dst := _resolve_target(f.dst_key, item, pick)
	if dst.is_empty():
		f.waiting_for = "ziel"
		return
	_reserve_source(pick_key)
	_reserve_sink(dst["key"])
	f.job = {"src": pick_key, "dst": dst["key"], "pick": pick, "drop": dst["cell"]}
	f.state = SimForklift.State.TO_PICK
	f.path = _path(f.cell, pick, {})
	f.wait_t = 0.0


## True when the target setting [param key] can take [param item] now.
func _target_takes(key: String, item: Dictionary) -> bool:
	if key == RACKS:
		for k: String in access:
			if k.begins_with("rack:") and _sink_takes(k, item):
				return true
		return false
	return access.has(key) and _sink_takes(key, item)


## Concrete drop place for a target setting: the station itself, or the
## nearest rack with room for [code]RACKS[/code]. {"key","cell"} or {}.
func _resolve_target(key: String, item: Dictionary, from: Vector2i) -> Dictionary:
	var dist := _distances(from)
	if key != RACKS:
		if not access.has(key) or not _sink_takes(key, item):
			return {}
		var c := _nearest(access[key], dist)
		return {} if c.x == -9999 else {"key": key, "cell": c}
	var best := {}
	for k: String in access:
		if not k.begins_with("rack:") or not _sink_takes(k, item):
			continue
		var c := _nearest(access[k], dist)
		if c.x != -9999 and (best.is_empty() or int(dist[c]) < int(best["dist"])):
			best = {"key": k, "cell": c, "dist": dist[c]}
	return best


## Sets where forklift [param f] picks up and where it brings pallets.
## Keys come from [method pickup_places] and [method target_places]
## ("" clears). Returns "" or an error text.
func set_job(f: SimForklift, src_key: String, dst_key: String) -> String:
	if not src_key.is_empty() and not pickup_places().has(src_key):
		return "Dort kann der Stapler nichts abholen"
	if not dst_key.is_empty() and not target_places().has(dst_key):
		return "Dorthin kann der Stapler nichts bringen"
	if src_key == RACKS and dst_key == RACKS:
		return "Von Regal zu Regal umlagern geht nicht"
	if f.src_key == src_key and f.dst_key == dst_key:
		return ""
	_cancel(f)
	f.src_key = src_key
	f.dst_key = dst_key
	f.assign_t = 0.0
	return ""


## Places a forklift can pick up from (reachable by track): entry docks,
## palletizers, and the racks as one group. Key -> station cell.
func pickup_places() -> Dictionary:
	var out := {}
	for key: String in access:
		var parts := key.split(":")
		if parts[0] == "dock":
			var d: SimDock = sim.docks[int(parts[1])]
			if d.is_input and not d.is_spawnbox and _pallet_dock(d):
				out[key] = d.cell
		elif parts[0] == "conv":
			var cv: SimConverter = sim.converters[int(parts[1])]
			if cv.is_palletizer():
				out[key] = cv.cell
		elif parts[0] == "rack":
			out[RACKS] = Vector2i(-1, -1)
	return out


## Places a forklift can bring pallets to: exit docks, unpackers and the
## racks as one group. Key -> station cell.
func target_places() -> Dictionary:
	var out := {}
	for key: String in access:
		var parts := key.split(":")
		if parts[0] == "dock":
			var d: SimDock = sim.docks[int(parts[1])]
			if not d.is_input and _pallet_dock(d):
				out[key] = d.cell
		elif parts[0] == "conv":
			var cv: SimConverter = sim.converters[int(parts[1])]
			if not cv.is_palletizer():
				out[key] = cv.cell
		elif parts[0] == "rack":
			out[RACKS] = Vector2i(-1, -1)
	return out


## Truck and train docks, and of the floor connections only the freight lift.
func _pallet_dock(d: SimDock) -> bool:
	return not d.vertical or String(sim.reg.get_def(d.def_id).get("carries", "")) == "pallets"


## Station key of the dock or converter at [param c], or [code]RACKS[/code]
## for a rack cell, or "" (used to restore settings from blueprints).
func key_at(c: Vector2i) -> String:
	var occ: Dictionary = sim.occupancy.get(c, {})
	match occ.get("kind", ""):
		"dock":
			return "dock:%d" % int(occ["id"])
		"converter":
			return "conv:%d" % int(occ["id"])
		"rack":
			return RACKS
	return ""


## Cell of the station behind [param key] (for blueprints), or (-1, -1).
func cell_of(key: String) -> Vector2i:
	if key == RACKS:
		for r: SimRack in sim.racks.values():
			return r.origin
		return Vector2i(-1, -1)
	var parts := key.split(":")
	if parts.size() < 2:
		return Vector2i(-1, -1)
	if parts[0] == "dock" and sim.docks.has(int(parts[1])):
		return (sim.docks[int(parts[1])] as SimDock).cell
	if parts[0] == "conv" and sim.converters.has(int(parts[1])):
		return (sim.converters[int(parts[1])] as SimConverter).cell
	return Vector2i(-1, -1)


## The pallet a non-rack source has ready for a forklift, or {}.
func _source_item(key: String) -> Dictionary:
	var parts := key.split(":")
	var id := int(parts[1])
	if parts[0] == "dock":
		var d: SimDock = sim.docks.get(id)
		if d != null and d.is_input:
			for it: Dictionary in d.fork_out:
				if not bool(it.get("res", false)):
					return it
	elif parts[0] == "conv":
		var cv: SimConverter = sim.converters.get(id)
		if cv != null and cv.is_palletizer() and cv.output_belts.is_empty():
			for it: Dictionary in cv.pending:
				if not bool(it.get("res", false)):
					return it
	return {}


func _sink_takes(key: String, item: Dictionary) -> bool:
	var parts := key.split(":")
	var id := int(parts[1])
	match parts[0]:
		"rack":
			return (sim.racks[id] as SimRack).free_places() > 0
		"dock":
			var d: SimDock = sim.docks.get(id)
			return d != null and not d.is_input and int(_dock_res.get(key, 0)) < _dock_res_max
		"conv":
			var cv: SimConverter = sim.converters.get(id)
			if cv == null or int(_dock_res.get(key, 0)) > 0 or cv.amount > 0.0:
				return false
			var liquid := sim.reg.is_liquid(String(item["p"]))
			return (cv.kind == "unpacker" and not liquid) or (cv.kind == "liquid_unpacker" and liquid)
	return false


func _reserve_source(key: String) -> void:
	if key.begins_with("rack:"):
		var r: SimRack = sim.racks[int(key.split(":")[1])]
		r.items[r.first_unreserved()]["res"] = true
	else:
		_source_item(key)["res"] = true


func _reserve_sink(key: String) -> void:
	if key.begins_with("rack:"):
		(sim.racks[int(key.split(":")[1])] as SimRack).reserved_in += 1
	else:
		_dock_res[key] = int(_dock_res.get(key, 0)) + 1


func _release_sink(key: String) -> void:
	if key.begins_with("rack:"):
		var r: SimRack = sim.racks.get(int(key.split(":")[1]))
		if r != null:
			r.reserved_in = maxi(0, r.reserved_in - 1)
	else:
		_dock_res[key] = maxi(0, int(_dock_res.get(key, 0)) - 1)


## Recounts sink promises from the jobs (after a layout change).
func _recount_reservations() -> void:
	_dock_res.clear()
	for r: SimRack in sim.racks.values():
		r.reserved_in = 0
	for f in forklifts:
		if not f.job.is_empty():
			_reserve_sink_count(f.job["dst"])


func _reserve_sink_count(key: String) -> void:
	if key.begins_with("rack:"):
		var r: SimRack = sim.racks.get(int(key.split(":")[1]))
		if r != null:
			r.reserved_in += 1
	else:
		_dock_res[key] = int(_dock_res.get(key, 0)) + 1


func _cancel(f: SimForklift) -> void:
	if not f.job.is_empty():
		if f.state <= SimForklift.State.PICKING:
			_unreserve_source(f.job["src"])
		_release_sink(f.job["dst"])
	f.job = {}
	f.path.clear()
	f.state = SimForklift.State.IDLE


func _unreserve_source(key: String) -> void:
	var parts := key.split(":")
	var list: Array = []
	match parts[0]:
		"rack":
			var r: SimRack = sim.racks.get(int(parts[1]))
			if r != null:
				list = r.items
		"dock":
			var d: SimDock = sim.docks.get(int(parts[1]))
			if d != null:
				list = d.fork_out
		"conv":
			var cv: SimConverter = sim.converters.get(int(parts[1]))
			if cv != null:
				list = cv.pending
	for it: Dictionary in list:
		if bool(it.get("res", false)):
			it.erase("res")
			return


func _pick(f: SimForklift, now: float) -> void:
	var parts := String(f.job["src"]).split(":")
	var list: Array = []
	match parts[0]:
		"rack":
			var r: SimRack = sim.racks.get(int(parts[1]))
			if r != null:
				list = r.items
		"dock":
			var d: SimDock = sim.docks.get(int(parts[1]))
			if d != null:
				list = d.fork_out
		"conv":
			var cv: SimConverter = sim.converters.get(int(parts[1]))
			if cv != null:
				list = cv.pending
	for i in list.size():
		if bool(list[i].get("res", false)):
			f.cargo = list[i]
			f.cargo.erase("res")
			list.remove_at(i)
			break
	if f.cargo.is_empty():
		_cancel(f)
		return
	if not String(f.job["src"]).begins_with("rack:"):
		in_meter.add(now, 1.0)
	f.state = SimForklift.State.TO_DROP
	f.path = _path(f.cell, f.job["drop"], {})
	f.wait_t = 0.0


func _drop(f: SimForklift, now: float) -> void:
	var key := String(f.job["dst"])
	var parts := key.split(":")
	var ok := false
	match parts[0]:
		"rack":
			var r: SimRack = sim.racks.get(int(parts[1]))
			if r != null:
				r.reserved_in = maxi(0, r.reserved_in - 1)
				r.items.append(f.cargo)
				ok = true
		"dock":
			var d: SimDock = sim.docks.get(int(parts[1]))
			if d != null and d.try_accept(f.cargo, now):
				ok = true
				_release_sink(key)
		"conv":
			var cv: SimConverter = sim.converters.get(int(parts[1]))
			if cv != null and cv.try_accept(f.cargo, now):
				ok = true
				_release_sink(key)
	if not ok:
		if not access.has(key):
			_redirect(f)
		return   # dock still loading: try again next step
	if not key.begins_with("rack:"):
		out_meter.add(now, 1.0)
	f.trip_meter.add(now, 1.0)
	f.cargo = {}
	f.job = {}
	f.state = SimForklift.State.IDLE
	f.assign_t = 0.0


## The drop place vanished while carrying: use the target setting again
## (another rack), else wait.
func _redirect(f: SimForklift) -> void:
	var dst := _resolve_target(f.dst_key, f.cargo, f.cell)
	if dst.is_empty():
		return
	_reserve_sink(dst["key"])
	f.job["dst"] = dst["key"]
	f.job["drop"] = dst["cell"]
	f.state = SimForklift.State.TO_DROP
	f.path = _path(f.cell, dst["cell"], {})


# --- driving ----------------------------------------------------------------

func _drive(f: SimForklift, dt: float) -> void:
	if f.moving:
		f.progress += _speed * dt
		if f.progress >= 1.0:
			f.cell = f.next
			f.moving = false
			f.progress = 0.0
		return
	if f.path.is_empty():
		return
	var nxt: Vector2i = f.path[0]
	if not sim.tracks.has(nxt) or (nxt - f.cell).length_squared() != 1:
		f.path = _path(f.cell, f.path.back(), {})
		return
	var d := FactorySim.DIRS.find(nxt - f.cell)
	f.dir = d
	if _blocked(f, nxt, d):
		f.wait_t += dt
		if f.wait_t >= _reroute:
			f.wait_t = 0.0
			var alt := _path(f.cell, f.path.back(), {nxt: true})
			if not alt.is_empty():
				f.path = alt
		return
	f.wait_t = 0.0
	f.path.pop_front()
	f.next = nxt
	f.moving = true
	f.progress = 0.0


## True when another forklift on the track drives into or through [param c]
## the same way as [param d] or across it. Oncoming traffic passes. After
## waiting, the lower id may cross first.
func _blocked(f: SimForklift, c: Vector2i, d: int) -> bool:
	for o in forklifts:
		if o == f or not o.on_track():
			continue
		var in_cell := o.cell == c or (o.moving and o.next == c)
		if not in_cell:
			continue
		if o.dir == d:
			return true
		if o.dir == (d + 2) % 4:
			continue
		if f.wait_t * 2.0 >= _reroute and f.id < o.id:
			continue
		return true
	return false


# --- graph ------------------------------------------------------------------

## Track distances (in cells) from [param start] to every reachable track cell.
func _distances(start: Vector2i) -> Dictionary:
	var dist := {start: 0}
	if not sim.tracks.has(start):
		return dist
	var queue: Array[Vector2i] = [start]
	var i := 0
	while i < queue.size():
		var c: Vector2i = queue[i]
		i += 1
		for d in FactorySim.DIRS:
			var n: Vector2i = c + d
			if sim.tracks.has(n) and not dist.has(n):
				dist[n] = int(dist[c]) + 1
				queue.append(n)
	return dist


func _nearest(cells: Array, dist: Dictionary) -> Vector2i:
	var best := Vector2i(-9999, -9999)
	for c: Vector2i in cells:
		if dist.has(c) and (best.x == -9999 or int(dist[c]) < int(dist[best])):
			best = c
	return best


## Shortest track path from [param a] to [param b] (excluding a), avoiding
## [param avoid] cells. Empty when unreachable or already there.
func _path(a: Vector2i, b: Vector2i, avoid: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if a == b:
		return out
	var prev := {a: a}
	var queue: Array[Vector2i] = [a]
	var i := 0
	while i < queue.size():
		var c: Vector2i = queue[i]
		i += 1
		if c == b:
			break
		for d in FactorySim.DIRS:
			var n: Vector2i = c + d
			if sim.tracks.has(n) and not prev.has(n) and not avoid.has(n):
				prev[n] = c
				queue.append(n)
	if not prev.has(b):
		return out
	var c := b
	while c != a:
		out.push_front(c)
		c = prev[c]
	return out


# --- stats ------------------------------------------------------------------

## Average share of time the forklifts had a job (0..1).
func utilisation(now: float) -> float:
	if forklifts.is_empty():
		return 0.0
	var s := 0.0
	for f in forklifts:
		s += f.busy_meter.fraction(now)
	return s / forklifts.size()


## Pallets waiting for a forklift at docks and palletizers.
func waiting_pallets() -> int:
	var n := 0
	for key: String in access:
		var parts := key.split(":")
		if parts[0] == "dock":
			var d: SimDock = sim.docks.get(int(parts[1]))
			if d != null:
				n += d.fork_out.size()
		elif parts[0] == "conv":
			var cv: SimConverter = sim.converters.get(int(parts[1]))
			if cv != null and cv.output_belts.is_empty():
				n += cv.pending.size()
	return n


## Pickup places with pallets waiting that no forklift is set to serve.
func unserved_pickups() -> Array[String]:
	var served := {}
	for f in forklifts:
		served[f.src_key] = true
	var out: Array[String] = []
	for key: String in access:
		if key.begins_with("rack:") or served.has(key):
			continue
		if not _source_item(key).is_empty():
			out.append(key)
	return out

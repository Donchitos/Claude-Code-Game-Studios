class_name FactorySim
extends RefCounted
## Simulation of one factory plot: a grid of cells holding machines, belts and
## docks. Pure data, no nodes, so it can be tested headless and later run on a
## multiplayer host. The view only reads it.

const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
const SPAWNBOX_ID := "spawnbox"

signal layout_changed

var reg: DataRegistry
var size: Vector2i
var time := 0.0
var belts: Dictionary = {}      ## Vector2i -> SimBelt
var machines: Dictionary = {}   ## int -> SimMachine
var docks: Dictionary = {}      ## int -> SimDock
var occupancy: Dictionary = {}  ## Vector2i -> {"kind": "machine"|"dock"|"belt", "id": int}
var _next_id := 1
var _belt_order: Array[Vector2i] = []

var _speed: float
var _spacing: float
var _corner: float
var _window: float


func _init(registry: DataRegistry, plot_size: Vector2i) -> void:
	reg = registry
	size = plot_size
	_speed = float(reg.bal("belt", "speed_cells_per_s", 0.5))
	_spacing = float(reg.bal("belt", "item_spacing", 0.5))
	_corner = float(reg.bal("belt", "corner_speed_factor", 0.6))
	_window = float(reg.bal("stats_window_s", "", 60.0))


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y


func is_edge(c: Vector2i) -> bool:
	return c.x == 0 or c.y == 0 or c.x == size.x - 1 or c.y == size.y - 1


## Why [param def_id] cannot go at [param origin], or "" when it can.
func placement_error(def_id: String, origin: Vector2i, rotation: int) -> String:
	var def := reg.get_def(def_id)
	if def.is_empty() and def_id != SPAWNBOX_ID:
		return "Unbekannter Bautyp"
	var fp := reg.footprint(def_id, rotation) if def_id != SPAWNBOX_ID else Vector2i.ONE
	for y in fp.y:
		for x in fp.x:
			var c := origin + Vector2i(x, y)
			if not in_bounds(c):
				return "Ausserhalb des Grundstücks"
			if occupancy.has(c):
				return "Zelle belegt"
	if bool(def.get("edge_only", false)) and not is_edge(origin):
		return "Docks nur am Rand des Grundstücks"
	if reg.machines.has(def_id) and reg.needs_pipes(def_id):
		return "Braucht Rohrleitungen (kommen in Schritt 3)"
	return ""


## Places a buildable. Returns the new entity id (belts return 0), or -1.
func place(def_id: String, origin: Vector2i, rotation: int) -> int:
	if not placement_error(def_id, origin, rotation).is_empty():
		return -1
	var id := -1
	if reg.machines.has(def_id):
		id = _next_id
		_next_id += 1
		var m := SimMachine.new(id, def_id, origin, rotation, reg, time)
		machines[id] = m
		for c in m.cells():
			occupancy[c] = {"kind": "machine", "id": id}
	elif reg.logistics.has(def_id):
		belts[origin] = SimBelt.new(origin, rotation % 4)
		occupancy[origin] = {"kind": "belt", "id": 0}
		id = 0
	elif reg.docks.has(def_id):
		var def: Dictionary = reg.docks[def_id]
		var input: bool = def.get("direction", "in") == "in"
		var rate := float(def.get("unload_per_minute" if input else "load_per_minute", 60.0))
		id = _next_id
		_next_id += 1
		var d := SimDock.new(id, def_id, origin, input, rate, _window, time)
		if input:
			var choices := reg.dock_products()
			d.product = choices[0] if not choices.is_empty() else ""
		docks[id] = d
		occupancy[origin] = {"kind": "dock", "id": id}
	_rebuild_topology()
	return id


## Debug source anywhere on the plot (/spawnbox).
func add_spawnbox(cell: Vector2i, product: String, rate_per_min: float) -> int:
	if not placement_error(SPAWNBOX_ID, cell, 0).is_empty():
		return -1
	var id := _next_id
	_next_id += 1
	var d := SimDock.new(id, SPAWNBOX_ID, cell, true, rate_per_min, _window, time)
	d.is_spawnbox = true
	d.product = product
	docks[id] = d
	occupancy[cell] = {"kind": "dock", "id": id}
	_rebuild_topology()
	return id


## Removes whatever is at [param c]. Returns the def id removed, or "".
func remove_at(c: Vector2i) -> String:
	if not occupancy.has(c):
		return ""
	var occ: Dictionary = occupancy[c]
	var removed := ""
	match occ["kind"]:
		"belt":
			belts.erase(c)
			occupancy.erase(c)
			removed = "foerderband"
		"machine":
			var m: SimMachine = machines[occ["id"]]
			for mc in m.cells():
				occupancy.erase(mc)
			machines.erase(m.id)
			removed = m.def_id
		"dock":
			var d: SimDock = docks[occ["id"]]
			occupancy.erase(d.cell)
			docks.erase(d.id)
			removed = d.def_id
	_rebuild_topology()
	return removed


## Changes what an entry dock delivers.
func set_dock_product(dock_id: int, product: String) -> void:
	var d: SimDock = docks.get(dock_id)
	if d == null or not d.is_input:
		return
	d.product = product
	layout_changed.emit()


## Sets a machine's tier. Returns false if it does not exist or is at the top.
func set_machine_tier(machine_id: int, tier: int) -> bool:
	var m: SimMachine = machines.get(machine_id)
	if m == null or tier < 0 or tier >= reg.tiers_of(m.def_id).size():
		return false
	m.set_tier(tier, reg)
	layout_changed.emit()
	return true


func clear() -> void:
	belts.clear()
	machines.clear()
	docks.clear()
	occupancy.clear()
	_rebuild_topology()


func machine_at(c: Vector2i) -> SimMachine:
	var occ: Dictionary = occupancy.get(c, {})
	if occ.get("kind", "") == "machine":
		return machines[occ["id"]]
	return null


func dock_at(c: Vector2i) -> SimDock:
	var occ: Dictionary = occupancy.get(c, {})
	if occ.get("kind", "") == "dock":
		return docks[occ["id"]]
	return null


## Recomputes corners and which belts each machine/dock can push onto.
func _rebuild_topology() -> void:
	_belt_order.clear()
	for c: Vector2i in belts:
		_belt_order.append(c)
	_belt_order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	for c: Vector2i in belts:
		var b: SimBelt = belts[c]
		var behind := c - DIRS[b.dir]
		var straight := belts.has(behind) and (belts[behind] as SimBelt).dir == b.dir
		var side := false
		for d in 4:
			if d == b.dir or d == (b.dir + 2) % 4:
				continue
			var n := c - DIRS[d]
			if belts.has(n) and (belts[n] as SimBelt).dir == d:
				side = true
		b.curved = side and not straight
	for m: SimMachine in machines.values():
		m.output_belts = _outgoing_belts(m.cells())
	for d: SimDock in docks.values():
		d.output_belts.clear()
		if d.is_input:
			d.output_belts = _outgoing_belts([d.cell])
	layout_changed.emit()


## Belts adjacent to [param cells] whose direction points away from them.
func _outgoing_belts(cells: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c: Vector2i in cells:
		for d in 4:
			var n: Vector2i = c + DIRS[d]
			if cells.has(n) or not belts.has(n):
				continue
			if (belts[n] as SimBelt).dir == d and not out.has(n):
				out.append(n)
	return out


## Advances the plot by [param dt] seconds of game time.
func step(dt: float) -> void:
	time += dt
	# 1. Entry docks and spawnboxes send pieces onto belts.
	for d: SimDock in docks.values():
		if d.is_input:
			var ready := d.produce(dt)
			d.blocked = false
			for i in ready:
				if not _push_from(d.output_belts, d.next_belt_index(), d.product):
					d.blocked = true
					break
				d.consume_one()
				d.meter.add(time, 1.0)
		else:
			d.refill(dt)
	# 2. Belts move pieces and hand them over.
	for c in _belt_order:
		_step_belt(belts[c], dt)
	# 3. Machines craft and push output.
	for m: SimMachine in machines.values():
		m.step(dt, time)
		var tries := m.output_belts.size()
		while tries > 0:
			var p := m.peek_output()
			if p.is_empty():
				break
			if _push_from(m.output_belts, m.next_belt_index(), p):
				m.take_output(p)
				tries = m.output_belts.size()
			else:
				tries -= 1


func _push_from(outs: Array[Vector2i], start: int, product: String) -> bool:
	if start < 0:
		return false
	for i in outs.size():
		var b: SimBelt = belts[outs[(start + i) % outs.size()]]
		if b.entry_free(_spacing):
			b.push(product)
			return true
	return false


func _step_belt(b: SimBelt, dt: float) -> void:
	if b.items.is_empty():
		return
	var v := _speed * (_corner if b.curved else 1.0)
	# Hand over the front piece.
	var front: Dictionary = b.items[0]
	if float(front["pos"]) >= 1.0 and _hand_over(b, String(front["p"])):
		b.items.remove_at(0)
	# Advance the rest, keeping spacing.
	var limit := 1.0
	for it: Dictionary in b.items:
		it["pos"] = minf(float(it["pos"]) + v * dt, limit)
		limit = float(it["pos"]) - _spacing


func _hand_over(b: SimBelt, product: String) -> bool:
	var t := b.target()
	if belts.has(t):
		var nb: SimBelt = belts[t]
		if nb.dir == (b.dir + 2) % 4:
			return false
		if nb.entry_free(_spacing):
			nb.push(product)
			return true
		return false
	var occ: Dictionary = occupancy.get(t, {})
	match occ.get("kind", ""):
		"machine":
			return (machines[occ["id"]] as SimMachine).try_accept(product)
		"dock":
			var d: SimDock = docks[occ["id"]]
			if not d.is_input:
				return d.try_accept(product, time)
	return false


## Pieces currently on belts (for rendering and tests).
func items_on_belts() -> int:
	var n := 0
	for b: SimBelt in belts.values():
		n += b.items.size()
	return n


## Delivered pieces per minute at all exit docks, by product.
func delivered_per_minute() -> Dictionary:
	var out := {}
	for d: SimDock in docks.values():
		if d.is_input:
			continue
		for p: String in d.product_meters:
			out[p] = float(out.get(p, 0.0)) + (d.product_meters[p] as RateMeter).per_minute(time)
	return out

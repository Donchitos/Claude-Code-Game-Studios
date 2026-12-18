class_name FactorySim
extends RefCounted
## Simulation of one factory plot: a grid of cells holding machines, belts,
## pallet converters, docks, forklift tracks and pallet racks, plus a second
## layer of pipes (pipes may run over belts and tracks, never through
## machines). Forklifts drive on the tracks (see ForkliftSystem). Pure data, no nodes, so it can be tested headless and later run on a
## multiplayer host. The view only reads it.

const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
const SPAWNBOX_ID := "spawnbox"

signal layout_changed

var reg: DataRegistry
var size: Vector2i
var time := 0.0
var belts: Dictionary = {}      ## Vector2i -> SimBelt
var crossings: Dictionary = {}  ## Vector2i -> Array of 4 SimBelt lanes, one per direction
var machines: Dictionary = {}   ## int -> SimMachine
var docks: Dictionary = {}      ## int -> SimDock
var converters: Dictionary = {} ## int -> SimConverter
var pipes: Dictionary = {}      ## Vector2i -> true (pipe layer)
var nets: Array[SimPipeNet] = []
var net_of: Dictionary = {}     ## Vector2i -> SimPipeNet
var tracks: Dictionary = {}     ## Vector2i -> true (forklift track cells)
var racks: Dictionary = {}      ## int -> SimRack
var decor: Dictionary = {}      ## int -> {"id", "def", "origin": Vector2i, "rotation", "size": Vector2i} (cosmetic only)
var warehouse: ForkliftSystem
## Cosmetic office floor (concept "Mehrstöckige Fabriken": Büro,
## Pausenraum): no production, only decor may be built here.
var office := false
var occupancy: Dictionary = {}  ## Vector2i -> {"kind": "machine"|"dock"|"belt"|"crossing"|"converter"|"track"|"rack"|"decor", "id": int}
var _next_id := 1
var _belt_order: Array[Vector2i] = []

var _speed: float
var _spacing: float
var _corner: float
var _crossing: float
var _window: float


func _init(registry: DataRegistry, plot_size: Vector2i) -> void:
	reg = registry
	size = plot_size
	_speed = float(reg.bal("belt", "speed_cells_per_s", 0.5))
	_spacing = float(reg.bal("belt", "item_spacing", 0.5))
	_corner = float(reg.bal("belt", "corner_speed_factor", 0.6))
	_crossing = float(reg.bal("belt", "crossing_speed_factor", 0.7))
	_window = float(reg.bal("stats_window_s", "", 60.0))
	warehouse = ForkliftSystem.new(self, _window, 0.0)


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y


func is_edge(c: Vector2i) -> bool:
	return c.x == 0 or c.y == 0 or c.x == size.x - 1 or c.y == size.y - 1


## Why [param def_id] cannot go at [param origin], or "" when it can.
func placement_error(def_id: String, origin: Vector2i, rotation: int) -> String:
	var def := reg.get_def(def_id)
	if def.is_empty() and def_id != SPAWNBOX_ID:
		return "Unbekannter Bautyp"
	if office and reg.logistics_kind(def_id) != "decor":
		return "Büro-Stockwerk: nur Einrichtung (Kategorie Deko)"
	if reg.logistics_kind(def_id) == "pipe":
		return _pipe_error(origin)
	if reg.logistics_kind(def_id) == "forklift":
		if not tracks.has(origin):
			return "Stapler nur auf eine Stapler-Strecke stellen"
		if warehouse.forklift_at(origin) != null:
			return "Hier steht schon ein Stapler"
		return ""
	var fp := reg.footprint(def_id, rotation) if def_id != SPAWNBOX_ID else Vector2i.ONE
	for y in fp.y:
		for x in fp.x:
			var c := origin + Vector2i(x, y)
			if not in_bounds(c):
				return "Ausserhalb des Grundstücks"
			if occupancy.has(c):
				return "Zelle belegt"
			if pipes.has(c) and reg.logistics_kind(def_id) != "belt":
				return "Zelle belegt (Rohrleitung)"
	if bool(def.get("edge_only", false)):
		for y in fp.y:
			for x in fp.x:
				if not is_edge(origin + Vector2i(x, y)):
					return "Docks nur am Rand des Grundstücks" if fp == Vector2i.ONE else "Zug-Dock ganz entlang des Rands legen (R dreht)"
	return ""


## Pipes go on free cells or over belts. Joining two networks that carry
## different liquids is refused.
func _pipe_error(c: Vector2i) -> String:
	if not in_bounds(c):
		return "Ausserhalb des Grundstücks"
	if pipes.has(c):
		return "Hier liegt schon eine Rohrleitung"
	var occ: Dictionary = occupancy.get(c, {})
	if not occ.is_empty() and occ["kind"] != "belt" and occ["kind"] != "track":
		return "Zelle belegt"
	var seen := ""
	for d in DIRS:
		var n: SimPipeNet = net_of.get(c + d)
		if n == null or n.fluid.is_empty():
			continue
		if seen.is_empty():
			seen = n.fluid
		elif seen != n.fluid:
			return "Würde %s und %s mischen" % [reg.display_name(seen), reg.display_name(n.fluid)]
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
	elif reg.logistics_kind(def_id) == "pipe":
		pipes[origin] = true
		id = 0
	elif reg.logistics_kind(def_id) == "track":
		tracks[origin] = true
		occupancy[origin] = {"kind": "track", "id": 0}
		id = 0
	elif reg.logistics_kind(def_id) == "rack":
		id = _next_id
		_next_id += 1
		var r := SimRack.new(id, def_id, origin, rotation, reg)
		racks[id] = r
		for c in r.cells():
			occupancy[c] = {"kind": "rack", "id": id}
	elif reg.logistics_kind(def_id) == "forklift":
		id = _next_id
		_next_id += 1
		warehouse.add(id, origin, time)
	elif reg.logistics_kind(def_id) == "decor":
		id = _next_id
		_next_id += 1
		var fp := reg.footprint(def_id, rotation)
		decor[id] = {"id": id, "def": def_id, "origin": origin, "rotation": rotation, "size": fp}
		for y in fp.y:
			for x in fp.x:
				occupancy[origin + Vector2i(x, y)] = {"kind": "decor", "id": id}
	elif reg.logistics_kind(def_id) == "crossing":
		var lanes: Array = []
		for d in 4:
			var lane := SimBelt.new(origin, d)
			lane.speed_factor = _crossing
			lanes.append(lane)
		crossings[origin] = lanes
		occupancy[origin] = {"kind": "crossing", "id": 0}
		id = 0
	elif reg.is_converter(def_id):
		id = _next_id
		_next_id += 1
		converters[id] = SimConverter.new(id, def_id, origin, reg, _window, time)
		occupancy[origin] = {"kind": "converter", "id": id}
	elif reg.logistics.has(def_id):
		belts[origin] = SimBelt.new(origin, rotation % 4)
		occupancy[origin] = {"kind": "belt", "id": 0}
		id = 0
	elif reg.docks.has(def_id):
		var def: Dictionary = reg.docks[def_id]
		var input: bool = def.get("direction", "in") == "in"
		var rate := float(def.get("unload_per_minute" if input else "load_per_minute", 60.0))
		var prate := float(def.get("unload_pallets_per_minute" if input else "load_pallets_per_minute", 4.0))
		id = _next_id
		_next_id += 1
		var d := SimDock.new(id, def_id, origin, input, rate, prate, _window, time)
		d.rotation = rotation % 4
		var fp := reg.footprint(def_id, rotation)
		d.cells.clear()
		for y in fp.y:
			for x in fp.x:
				d.cells.append(origin + Vector2i(x, y))
		if input:
			var choices := reg.dock_products()
			d.product = choices[0] if not choices.is_empty() else ""
		docks[id] = d
		for dc in d.cells:
			occupancy[dc] = {"kind": "dock", "id": id}
	_rebuild_topology()
	return id


## Debug source anywhere on the plot (/spawnbox). A liquid spawnbox pushes
## [param rate_per_min] litres per minute into adjacent pipes.
func add_spawnbox(cell: Vector2i, product: String, rate_per_min: float) -> int:
	if not placement_error(SPAWNBOX_ID, cell, 0).is_empty():
		return -1
	var id := _next_id
	_next_id += 1
	var d := SimDock.new(id, SPAWNBOX_ID, cell, true, rate_per_min, 0.0, _window, time)
	d.is_spawnbox = true
	d.product = product
	docks[id] = d
	occupancy[cell] = {"kind": "dock", "id": id}
	_rebuild_topology()
	return id


## One end of a floor connection ([param def_id] of kind "vertical"): the
## sending end takes pieces/pallets from belts (or forklifts) like an exit
## dock, the receiving end hands them out like a coupled entry dock. A riser
## end only joins the pipes next to it. See FactoryPlot.place_vertical.
func add_vertical_end(def_id: String, cell: Vector2i, receiving: bool) -> int:
	if not placement_error(def_id, cell, 0).is_empty():
		return -1
	var def := reg.get_def(def_id)
	var id := _next_id
	_next_id += 1
	var d := SimDock.new(id, def_id, cell, receiving, float(def.get("per_minute", 0.0)), float(def.get("pallets_per_minute", 0.0)), _window, time)
	d.vertical = true
	d.linked = true
	d.link_cap = int(reg.bal("dock_link", "buffer_items", 30))
	docks[id] = d
	occupancy[cell] = {"kind": "dock", "id": id}
	_rebuild_topology()
	return id


## Turns a floor connection end around (sending <-> receiving). Goods on
## the way are dropped by the caller.
func set_vertical_receiving(dock_id: int, receiving: bool) -> void:
	var d: SimDock = docks.get(dock_id)
	if d == null or not d.vertical:
		return
	d.is_input = receiving
	d.inbox.clear()
	d.outbox.clear()
	d.fork_out.clear()
	_rebuild_topology()


## Puts a forklift back on track cell [param c] even if another one stands
## there (loading a save or blueprint: parked forklifts may share a cell).
## Returns its id, or -1 off the tracks.
func restore_forklift(c: Vector2i) -> int:
	if not tracks.has(c):
		return -1
	var id := _next_id
	_next_id += 1
	warehouse.add(id, c, time)
	_rebuild_topology()
	return id


## Removes whatever is at [param c]. Returns the def id removed, or "".
func remove_at(c: Vector2i) -> String:
	var f := warehouse.forklift_at(c)
	if f != null:
		warehouse.remove(f)
		_rebuild_topology()
		return "stapler"
	if pipes.has(c):
		pipes.erase(c)
		_rebuild_topology()
		return "rohrleitung"
	if not occupancy.has(c):
		return ""
	var occ: Dictionary = occupancy[c]
	var removed := ""
	match occ["kind"]:
		"track":
			tracks.erase(c)
			occupancy.erase(c)
			removed = "staplerweg"
		"rack":
			var r: SimRack = racks[occ["id"]]
			for rc in r.cells():
				occupancy.erase(rc)
			racks.erase(r.id)
			removed = r.def_id
		"decor":
			var e: Dictionary = decor[occ["id"]]
			for y in (e["size"] as Vector2i).y:
				for x in (e["size"] as Vector2i).x:
					occupancy.erase((e["origin"] as Vector2i) + Vector2i(x, y))
			decor.erase(e["id"])
			removed = String(e["def"])
		"converter":
			var cv: SimConverter = converters[occ["id"]]
			occupancy.erase(cv.cell)
			converters.erase(cv.id)
			removed = cv.def_id
		"belt":
			belts.erase(c)
			occupancy.erase(c)
			removed = "foerderband"
		"crossing":
			crossings.erase(c)
			occupancy.erase(c)
			removed = "bandkreuzung"
		"machine":
			var m: SimMachine = machines[occ["id"]]
			for mc in m.cells():
				occupancy.erase(mc)
			machines.erase(m.id)
			removed = m.def_id
		"dock":
			var d: SimDock = docks[occ["id"]]
			for dc in d.cells:
				occupancy.erase(dc)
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
	if reg.is_liquid(product) and not d.is_spawnbox:
		d.as_pallets = true
	layout_changed.emit()


## Entry dock: deliver pallets instead of pieces (liquids always as pallets).
func set_dock_pallets(dock_id: int, on: bool) -> void:
	var d: SimDock = docks.get(dock_id)
	if d == null or not d.is_input or d.is_spawnbox:
		return
	d.as_pallets = on or reg.is_liquid(d.product)
	layout_changed.emit()


## Empties a pipe network and unlocks its liquid.
func flush_net_at(c: Vector2i) -> bool:
	var n: SimPipeNet = net_of.get(c)
	if n == null:
		return false
	n.flush()
	layout_changed.emit()
	return true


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
	crossings.clear()
	machines.clear()
	docks.clear()
	converters.clear()
	pipes.clear()
	tracks.clear()
	racks.clear()
	decor.clear()
	warehouse.forklifts.clear()
	nets.clear()
	net_of.clear()
	occupancy.clear()
	_rebuild_topology()


func machine_at(c: Vector2i) -> SimMachine:
	var occ: Dictionary = occupancy.get(c, {})
	if occ.get("kind", "") == "machine":
		return machines[occ["id"]]
	return null


func converter_at(c: Vector2i) -> SimConverter:
	var occ: Dictionary = occupancy.get(c, {})
	if occ.get("kind", "") == "converter":
		return converters[occ["id"]]
	return null


func rack_at(c: Vector2i) -> SimRack:
	var occ: Dictionary = occupancy.get(c, {})
	if occ.get("kind", "") == "rack":
		return racks[occ["id"]]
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
	_rebuild_nets()
	warehouse.rebuild()
	for m: SimMachine in machines.values():
		m.output_belts = _outgoing_belts(m.cells())
		m.nets = _adjacent_nets(m.cells())
	for cv: SimConverter in converters.values():
		cv.output_belts = _outgoing_belts([cv.cell])
		cv.nets = _adjacent_nets([cv.cell])
	for d: SimDock in docks.values():
		d.output_belts.clear()
		d.nets.clear()
		if d.is_input:
			d.output_belts = _outgoing_belts(d.cells)
		if d.is_input or d.vertical:
			d.nets = _adjacent_nets(d.cells)
	layout_changed.emit()


## Flood-fills the pipe layer into networks. Liquid and content carry over
## from the old networks cell by cell, so editing keeps what is in the pipes.
func _rebuild_nets() -> void:
	var old_fluid := {}
	var old_share := {}
	for n: SimPipeNet in nets:
		var share := n.content / maxf(1.0, float(n.cells.size()))
		for c: Vector2i in n.cells:
			old_fluid[c] = n.fluid
			old_share[c] = share
	nets.clear()
	net_of.clear()
	var keys: Array = pipes.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	for start: Vector2i in keys:
		if net_of.has(start):
			continue
		var n := SimPipeNet.new(nets.size() + 1, _window, time)
		var stack: Array[Vector2i] = [start]
		net_of[start] = n
		while not stack.is_empty():
			var c: Vector2i = stack.pop_back()
			n.cells.append(c)
			if n.fluid.is_empty():
				n.fluid = String(old_fluid.get(c, ""))
			n.content += float(old_share.get(c, 0.0)) if String(old_fluid.get(c, "")) == n.fluid else 0.0
			for d in DIRS:
				var nc: Vector2i = c + d
				if pipes.has(nc) and not net_of.has(nc):
					net_of[nc] = n
					stack.append(nc)
		n.configure(reg)
		nets.append(n)


## Pipe networks that touch [param cells] from the side.
func _adjacent_nets(cells: Array) -> Array[SimPipeNet]:
	var out: Array[SimPipeNet] = []
	for c: Vector2i in cells:
		for d in DIRS:
			var n: SimPipeNet = net_of.get(c + d)
			if n != null and not cells.has(c + d) and not out.has(n):
				out.append(n)
	return out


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
	for n: SimPipeNet in nets:
		n.begin_step(dt)
	# 1. Entry docks and spawnboxes send pieces or pallets onto belts
	#    (a liquid spawnbox fills the adjacent pipes instead).
	for d: SimDock in docks.values():
		if d.is_input and d.is_spawnbox and reg.is_liquid(d.product):
			_spawn_liquid(d, dt)
		elif d.is_input and d.linked:
			_deliver_linked(d, dt)
		elif d.is_input:
			var ready := d.produce(dt)
			d.blocked = false
			var item := SimBelt.pallet(d.product, reg.pallet_size(d.product)) if d.as_pallets else SimBelt.piece(d.product)
			for i in ready:
				if not _dock_emit(d, item):
					d.blocked = true
					break
				d.consume_one()
				d.meter.add(time, 1.0)
				if d.as_pallets:
					d.pallet_meter.add(time, 1.0)
		else:
			d.refill(dt)
	# 2. Converters pack, unpack, fill and drain.
	for cv: SimConverter in converters.values():
		cv.step(dt, time)
		cv.blocked = false
		while not cv.pending.is_empty():
			if not _push_from(cv.output_belts, cv.next_belt_index(), cv.pending[0]):
				cv.blocked = true
				break
			cv.pending.remove_at(0)
		var ready := cv.unpack_ready(dt)
		for i in ready:
			if not _push_from(cv.output_belts, cv.next_belt_index(), SimBelt.piece(cv.product)):
				cv.blocked = true
				break
			cv.unpacked_one(time)
	# 3. Belts move items and hand them over.
	for c in _belt_order:
		_step_belt(belts[c], dt)
	for lanes: Array in crossings.values():
		for lane: SimBelt in lanes:
			_step_belt(lane, dt)
	# 4. Machines take liquids, craft, and push output.
	for m: SimMachine in machines.values():
		if not m.liquid.is_empty():
			m.pull_liquids(time)
		m.step(dt, time)
		if not m.liquid.is_empty():
			m.push_liquids(time)
		var tries := m.output_belts.size()
		while tries > 0:
			var p := m.peek_output()
			if p.is_empty():
				break
			if _push_from(m.output_belts, m.next_belt_index(), SimBelt.piece(p)):
				m.take_output(p)
				tries = m.output_belts.size()
			else:
				tries -= 1
	# 5. Forklifts move pallets between docks, converters and racks.
	if not warehouse.forklifts.is_empty():
		warehouse.step(dt, time)


## Sends an item out of an entry dock: onto a belt, or, for a pallet at a
## dock with no belt but a forklift track, into its waiting queue.
func _dock_emit(d: SimDock, item: Dictionary) -> bool:
	if d.output_belts.is_empty() and bool(item.get("pal", false)) and warehouse.access.has("dock:%d" % d.id):
		if d.fork_out.size() >= int(reg.bal("warehouse", "dock_pallet_queue", 4)):
			return false
		d.fork_out.append(item.duplicate())
		return true
	return _push_from(d.output_belts, d.next_belt_index(), item)


func _deliver_linked(d: SimDock, dt: float) -> void:
	d.linked_tick(dt)
	d.blocked = false
	while true:
		var item := d.linked_peek()
		if item.is_empty():
			break
		if not _dock_emit(d, item):
			d.blocked = true
			break
		d.linked_pop(time)


func _spawn_liquid(d: SimDock, dt: float) -> void:
	var budget := d.rate_per_min / 60.0 * dt
	d.blocked = not d.nets.is_empty()
	for n: SimPipeNet in d.nets:
		var put := n.push(d.product, budget, time)
		if put > 0.0:
			d.blocked = false
			budget -= put
			d.meter.add(time, put)


func _push_from(outs: Array[Vector2i], start: int, item: Dictionary) -> bool:
	if start < 0:
		return false
	for i in outs.size():
		var b: SimBelt = belts[outs[(start + i) % outs.size()]]
		if b.entry_free(_spacing):
			b.push(item)
			return true
	return false


func _step_belt(b: SimBelt, dt: float) -> void:
	if b.items.is_empty():
		return
	var v := _speed * (_corner if b.curved else 1.0) * b.speed_factor
	# Hand over the front piece.
	var front: Dictionary = b.items[0]
	if float(front["pos"]) >= 1.0 and _hand_over(b, front):
		b.items.remove_at(0)
	# Advance the rest, keeping spacing.
	var limit := 1.0
	for it: Dictionary in b.items:
		it["pos"] = minf(float(it["pos"]) + v * dt, limit)
		limit = float(it["pos"]) - _spacing


func _hand_over(b: SimBelt, item: Dictionary) -> bool:
	var t := b.target()
	if crossings.has(t):
		# Goods keep their direction through a crossing.
		var lane: SimBelt = crossings[t][b.dir]
		if lane.entry_free(_spacing):
			lane.push(item)
			return true
		return false
	if belts.has(t):
		var nb: SimBelt = belts[t]
		if nb.dir == (b.dir + 2) % 4:
			return false
		if nb.entry_free(_spacing):
			nb.push(item)
			return true
		return false
	var occ: Dictionary = occupancy.get(t, {})
	match occ.get("kind", ""):
		"machine":
			if bool(item.get("pal", false)):
				return false
			return (machines[occ["id"]] as SimMachine).try_accept(String(item["p"]))
		"converter":
			return (converters[occ["id"]] as SimConverter).try_accept(item, time)
		"dock":
			var d: SimDock = docks[occ["id"]]
			if not d.is_input:
				return d.try_accept(item, time)
	return false


## Power of this floor in kW: [installed, drawing now]. Only working
## machines draw power. In the test area every factory is connected.
func power_kw() -> Vector2:
	var total := 0.0
	var now := 0.0
	for m: SimMachine in machines.values():
		var kw := reg.machine_power_kw(m.def_id, m.tier)
		total += kw
		if m.crafting:
			now += kw
	return Vector2(total, now)


## Pieces currently on belts (for rendering and tests).
func items_on_belts() -> int:
	var n := 0
	for b: SimBelt in all_lanes():
		n += b.items.size()
	return n


## Belts plus the lanes of all belt crossings (for rendering and saving).
func all_lanes() -> Array[SimBelt]:
	var out: Array[SimBelt] = []
	for b: SimBelt in belts.values():
		out.append(b)
	for lanes: Array in crossings.values():
		for lane: SimBelt in lanes:
			out.append(lane)
	return out


## Delivered pieces (litres for liquids) per minute at all exit docks, by product.
func delivered_per_minute() -> Dictionary:
	var out := {}
	for d: SimDock in docks.values():
		if d.is_input or d.vertical:
			continue
		for p: String in d.product_meters:
			out[p] = float(out.get(p, 0.0)) + (d.product_meters[p] as RateMeter).per_minute(time)
	return out

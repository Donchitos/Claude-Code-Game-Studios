class_name FactoryPlot
extends RefCounted
## A factory plot placed in the test area: its floors, position and mode.
## Every floor is its own FactorySim grid of the same size; floor 0 is the
## ground floor (the only one with truck docks). Floor connections
## (vertical belt, freight lift, riser pipe) join a cell on one floor with
## the same cell on the floor above.

var id: int
var name: String
var size_id: String
var origin: Vector2i          ## cell offset in the test area
var floors: Array[FactorySim] = []
var current_floor := 0        ## floor shown and edited
var edit_mode := true         ## edit mode pauses this plot's time
## Floor connections: {"def": String, "cell": Vector2i, "lower": int,
## "up": bool, "lo": dock id on floor lower, "hi": dock id on floor lower+1}
var verticals: Array[Dictionary] = []

## The floor shown and edited right now.
var sim: FactorySim:
	get:
		return floors[clampi(current_floor, 0, floors.size() - 1)]


func _init(p_id: int, p_name: String, p_size_id: String, p_origin: Vector2i, sim_: FactorySim) -> void:
	id = p_id
	name = p_name
	size_id = p_size_id
	origin = p_origin
	floors = [sim_]


## Ground floor (docks, links to other plots).
func ground() -> FactorySim:
	return floors[0]


func contains_world_cell(c: Vector2i) -> bool:
	var l := c - origin
	return floors[0].in_bounds(l)


func to_local(c: Vector2i) -> Vector2i:
	return c - origin


## "EG", "OG 1", "OG 2" ...
static func floor_name(i: int) -> String:
	return "EG" if i == 0 else "OG %d" % i


## Adds a floor on top; [param office] makes it a cosmetic office floor,
## which must stay the top one. Returns "" or an error text (money is the
## caller's).
func add_floor(max_floors: int, office: bool = false) -> String:
	if floors.size() >= max_floors:
		return "Höchstens %d Stockwerke" % max_floors
	if floors[-1].office:
		return "Über dem Büro-Stockwerk geht es nicht weiter"
	floors.append(FactorySim.new(floors[0].reg, floors[0].size))
	floors[-1].time = floors[0].time
	floors[-1].office = office
	return ""


## Removes the top floor if nothing is built on it.
func remove_top_floor() -> String:
	if floors.size() <= 1:
		return "Das Erdgeschoss bleibt"
	var top := floors[-1]
	var only_decor := true
	for c: Vector2i in top.occupancy:
		if String(top.occupancy[c]["kind"]) != "decor":
			only_decor = false
	# An office floor goes with its furniture; a production floor must be empty.
	if not (top.office and only_decor) and (not top.occupancy.is_empty() or not top.pipes.is_empty()):
		return "Das oberste Stockwerk ist nicht leer"
	floors.pop_back()
	current_floor = mini(current_floor, floors.size() - 1)
	return ""


## Why [param def_id] (kind "vertical") cannot connect [param cell] on
## floor [param lower] with the floor above, or "".
func vertical_error(def_id: String, cell: Vector2i, lower: int) -> String:
	if lower + 1 >= floors.size():
		return "Erst ein Stockwerk darüber bauen"
	if floors[lower + 1].office:
		return "Ins Büro-Stockwerk führt keine Förderung"
	for f in [lower, lower + 1]:
		var e := floors[f].placement_error(def_id, cell, 0)
		if not e.is_empty():
			return "%s: %s" % [floor_name(f), e]
	return ""


## Builds a floor connection from [param lower] to the floor above at
## [param cell]. Sends upwards at first. Returns "" or an error text.
func place_vertical(def_id: String, cell: Vector2i, lower: int, up: bool = true) -> String:
	var err := vertical_error(def_id, cell, lower)
	if not err.is_empty():
		return err
	var lo := floors[lower].add_vertical_end(def_id, cell, not up)
	var hi := floors[lower + 1].add_vertical_end(def_id, cell, up)
	verticals.append({"def": def_id, "cell": cell, "lower": lower, "up": up, "lo": lo, "hi": hi})
	floors[lower].layout_changed.emit()
	floors[lower + 1].layout_changed.emit()
	return ""


## The connection with an end at [param cell] on floor [param f], or {}.
func vertical_at(f: int, cell: Vector2i) -> Dictionary:
	for v: Dictionary in verticals:
		if v["cell"] == cell and (int(v["lower"]) == f or int(v["lower"]) + 1 == f):
			return v
	return {}


## Removes a floor connection (both ends). Returns its def id.
func remove_vertical(v: Dictionary) -> String:
	verticals.erase(v)
	var lower := int(v["lower"])
	for f in [lower, lower + 1]:
		if f < floors.size():
			var d := floors[f].dock_at(v["cell"])
			if d != null and d.vertical:
				floors[f].remove_at(v["cell"])
	return String(v["def"])


## Sets whether goods go up (true) or down. Goods on the way are dropped.
func set_vertical_up(v: Dictionary, up: bool) -> void:
	v["up"] = up
	var lower := int(v["lower"])
	floors[lower].set_vertical_receiving(int(v["lo"]), not up)
	floors[lower + 1].set_vertical_receiving(int(v["hi"]), up)


## Sending and receiving end of a connection: [SimDock, FactorySim, SimDock, FactorySim].
func vertical_ends(v: Dictionary) -> Array:
	var lower := int(v["lower"])
	var a: SimDock = floors[lower].docks.get(int(v["lo"]))
	var b: SimDock = floors[lower + 1].docks.get(int(v["hi"])) if lower + 1 < floors.size() else null
	if bool(v["up"]):
		return [a, floors[lower], b, floors[lower + 1] if lower + 1 < floors.size() else null]
	return [b, floors[lower + 1] if lower + 1 < floors.size() else null, a, floors[lower]]


## Advances every floor and moves goods through the floor connections.
func step(dt: float) -> void:
	for f: FactorySim in floors:
		f.step(dt)
	for v: Dictionary in verticals.duplicate():
		var e := vertical_ends(v)
		var src: SimDock = e[0]
		var dst: SimDock = e[2]
		if src == null or dst == null:
			# One end was removed directly on its floor: take the other one too.
			remove_vertical(v)
			continue
		var travel := float(floors[0].reg.get_def(String(v["def"])).get("travel_s", 0.0))
		while not src.outbox.is_empty() and dst.inbox.size() < src.link_cap:
			dst.inbox.append({"item": src.outbox.pop_front(), "wait": travel})
		var lpm := float(floors[0].reg.get_def(String(v["def"])).get("l_per_minute", 0.0))
		if lpm > 0.0:
			_pump(src, dst, lpm / 60.0 * dt, (e[3] as FactorySim).time)


## Riser: moves liquid from the pipes at the sending end to the pipes at the
## receiving end (same liquid, or empty pipes).
func _pump(src: SimDock, dst: SimDock, budget: float, now: float) -> void:
	for a: SimPipeNet in src.nets:
		if a.fluid.is_empty():
			continue
		for b: SimPipeNet in dst.nets:
			var amount := minf(budget, minf(a.available(a.fluid), b.room(a.fluid)))
			if amount <= 0.0:
				continue
			var got := a.pull(a.fluid, amount, now)
			var liquid := a.fluid
			b.push(liquid, got, now)
			src.meter.add(now, got)
			dst.meter.add(now, got)
			budget -= got
			if budget <= 0.0:
				return


## Everything built on all floors (for "is the plot empty").
func is_empty() -> bool:
	for f: FactorySim in floors:
		if not f.occupancy.is_empty() or not f.pipes.is_empty():
			return false
	return true

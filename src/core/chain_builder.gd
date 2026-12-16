class_name ChainBuilder
extends RefCounted
## Debug helper (/demo referenz <produkt>): builds the whole production chain
## of a product in the test area, one plot per machine, starting at raw
## material docks. Each plot is a "station": the machine in the middle,
## every input arrives over its own entry dock and belt (liquids as tank
## pallets through a liquid unpacker and a pipe), the output leaves over a
## belt (liquids: pipe and liquid palletizer) to an exit dock. Exit docks
## are coupled to the entry docks of the plot that needs the goods. A part
## used in several places gets a station for each use.
##
## It proves that every reference product can be built from scratch with
## the normal building blocks. Layouts are deliberately plain; they are the
## starting point for the player's own, better ones.

## The seven reference products of the concept (Phase 0 acceptance).
const REFERENCE: Array[String] = ["pc", "auto", "elektroauto", "smartphone", "windkraftanlage", "flugzeug", "frachtschiff"]
const MARGIN := 4   ## cells between plot edge and machine (dock, belt, unpacker, pipe)

var world: WorldSim
var reg: DataRegistry
var plots: Array[FactoryPlot] = []
var error := ""
var max_plots := 120
var columns := 6   ## plots per row in the grid the chain is laid out in
var _base := Vector2i.ZERO
var _producer: Dictionary = {}   ## product -> machine id


func _init(w: WorldSim) -> void:
	world = w
	reg = w.reg
	for id in reg.machine_order:
		for out: String in reg.machines[id]["recipe"]["outputs"]:
			if not _producer.has(out):
				_producer[out] = id


## Builds the chain of [param product]. Returns the plot with the final
## machine, or null with [member error] set. All plots start in edit mode.
func build(product: String) -> FactoryPlot:
	if not _producer.has(product):
		error = "Keine Maschine stellt %s her" % product
		return null
	_base = Vector2i(world.right_edge(), 0)
	return _station(product)


## Machines in the chain of [param product] (each counted once).
func machines_for(product: String) -> Array[String]:
	var out: Array[String] = []
	_collect(product, out)
	return out


func _collect(product: String, out: Array[String]) -> void:
	if _is_raw(product) or not _producer.has(product):
		return
	var m: String = _producer[product]
	if out.has(m):
		return
	out.append(m)
	for slot: String in reg.machines[m]["recipe"]["inputs"]:
		_collect(slot.split("|")[0], out)


func _is_raw(product: String) -> bool:
	return reg.products.get(product, {}).get("kind", "") == "raw" or not _producer.has(product)


## Smallest plot size that fits a machine of [param fp] with its docks.
func _size_for(fp: Vector2i) -> String:
	var need := maxi(fp.x + MARGIN + 4, fp.y + MARGIN + 3)
	for sid in reg.plot_order:
		if int(reg.plot_sizes[sid]["size"][0]) >= need and int(reg.plot_sizes[sid]["size"][1]) >= need:
			return sid
	return reg.plot_order[-1]


func _largest_plot() -> int:
	var n := 0
	for sid in reg.plot_order:
		n = maxi(n, int(reg.plot_sizes[sid]["size"][0]))
	return n


func _station(product: String) -> FactoryPlot:
	if not error.is_empty():
		return null
	if plots.size() >= max_plots:
		error = "Kette zu gross (mehr als %d Fabriken)" % max_plots
		return null
	var mid: String = _producer[product]
	var fp := reg.footprint(mid, 0)
	var pitch := _largest_plot() + reg.plot_gap_cells
	var i := plots.size()
	var plot := world.add_plot(_size_for(fp), _base + Vector2i(i % columns, i / columns) * pitch)
	plot.name = "%s (%s)" % [plot.name, reg.display_name(product)]
	plots.append(plot)
	var size := plot.ground().size
	var m := Vector2i(MARGIN, MARGIN)
	var e := world.build(plot, mid, m, 0)
	if not e.is_empty():
		error = "%s: %s" % [reg.display_name(mid), e]
		return null
	# Input slots: left side, then top, then bottom. Each slot: the cell next
	# to the machine, the direction goods move in, and the edge dock cell.
	var slots: Array = []
	for y in fp.y:
		slots.append({"cell": Vector2i(m.x - 1, m.y + y), "dir": 0, "dock": Vector2i(0, m.y + y)})
	for x in fp.x:
		slots.append({"cell": Vector2i(m.x + x, m.y - 1), "dir": 1, "dock": Vector2i(m.x + x, 0)})
	for x in fp.x:
		slots.append({"cell": Vector2i(m.x + x, m.y + fp.y), "dir": 3, "dock": Vector2i(m.x + x, size.y - 1)})
	var used: Array[Vector2i] = []
	var pipe_cells: Array[Vector2i] = []
	for slot_name: String in reg.machines[mid]["recipe"]["inputs"]:
		var p := slot_name.split("|")[0]
		var liquid := reg.is_liquid(p)
		var slot: Dictionary = {}
		for s: Dictionary in slots:
			if used.has(s["cell"]):
				continue
			if liquid and _touches(s["cell"], pipe_cells):
				continue
			slot = s
			break
		if slot.is_empty():
			error = "%s: zu wenig Platz für die Eingänge" % reg.display_name(mid)
			return null
		used.append(slot["cell"])
		e = _feed(plot, slot, liquid)
		if not e.is_empty():
			error = "%s: %s" % [reg.display_name(mid), e]
			return null
		if liquid:
			pipe_cells.append(slot["cell"])
		var dock := plot.ground().dock_at(slot["dock"])
		if _is_raw(p):
			plot.ground().set_dock_product(dock.id, p)
		else:
			var sub := _station(p)
			if sub == null:
				return null
			var out := sub.ground().dock_at(_exit_cell(sub))
			e = world.link_docks(sub, out.id, plot, dock.id)
			if not e.is_empty():
				error = e
				return null
	e = _drain(plot, mid, product, m, fp)
	if not e.is_empty():
		error = "%s: %s" % [reg.display_name(mid), e]
		return null
	return plot


func _touches(c: Vector2i, cells: Array[Vector2i]) -> bool:
	for o: Vector2i in cells:
		if absi(o.x - c.x) + absi(o.y - c.y) <= 1:
			return true
	return false


## Dock -> belts -> (liquid unpacker -> pipe) -> machine for one slot.
func _feed(plot: FactoryPlot, slot: Dictionary, liquid: bool) -> String:
	var e := world.build(plot, "dock_eingang", slot["dock"], 0)
	if not e.is_empty():
		return "Dock %s: %s" % [slot["dock"], e]
	var d := int(slot["dir"])
	var step: Vector2i = FactorySim.DIRS[d]
	var c: Vector2i = slot["dock"] + step
	var target: Vector2i = slot["cell"]
	var belt_end := target - step * (2 if liquid else 0)
	while true:
		e = world.build(plot, "foerderband", c, d)
		if not e.is_empty():
			return "Band %s: %s" % [c, e]
		if c == belt_end:
			break
		c += step
	if liquid:
		e = world.build(plot, "fluessig_entpacker", target - step, 0)
		if e.is_empty():
			e = world.build(plot, "rohrleitung", target, 0)
		if not e.is_empty():
			return e
	return ""


## Machine -> belt (or pipe -> liquid palletizer -> belt) -> exit dock.
func _drain(plot: FactoryPlot, _mid: String, product: String, m: Vector2i, fp: Vector2i) -> String:
	var size := plot.ground().size
	var c := Vector2i(m.x + fp.x, m.y)
	if reg.is_liquid(product):
		var e := world.build(plot, "rohrleitung", c, 0)
		if e.is_empty():
			e = world.build(plot, "fluessig_palettierer", c + Vector2i(1, 0), 0)
		if not e.is_empty():
			return e
		c += Vector2i(2, 0)
	while c.x < size.x - 1:
		var e := world.build(plot, "foerderband", c, 0)
		if not e.is_empty():
			return "Band %s: %s" % [c, e]
		c.x += 1
	return world.build(plot, "dock_ausgang", c, 0)


func _exit_cell(plot: FactoryPlot) -> Vector2i:
	return Vector2i(plot.ground().size.x - 1, MARGIN)

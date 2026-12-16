class_name SaveGame
extends RefCounted
## Saving and loading the whole test area as JSON: money and settings,
## every plot with all floors (layout as a Blueprint), what is inside the
## factory (goods on belts, machine buffers, rack pallets, pipe contents,
## palletizers, pallets waiting at docks or on forklifts) and the dock
## couplings. Goods travelling between plots or floors at save time are not
## kept. One running save (concept: slots are an open UX question).

const SCHEMA := 1
const DEFAULT_PATH := "user://savegame.json"


## The whole test area as plain data.
static func capture(world: WorldSim) -> Dictionary:
	var out := {
		"schema_version": SCHEMA,
		"money": world.money,
		"freebuild": world.freebuild,
		"infinite_money": world.infinite_money,
		"unlock_all": world.unlock_all,
		"next_plot_id": world.next_plot_id(),
		"plots": [],
		"links": [],
	}
	for p: FactoryPlot in world.plots:
		var e := {
			"id": p.id, "name": p.name, "size_id": p.size_id,
			"origin": [p.origin.x, p.origin.y], "edit_mode": p.edit_mode,
			"current_floor": p.current_floor, "time": p.ground().time,
			"layout": Blueprint.capture(p, p.name), "state": [],
		}
		for f: FactorySim in p.floors:
			e["state"].append(_capture_state(f))
		out["plots"].append(e)
	for l: Dictionary in world.links:
		var a := world.link_dock(l, "from")
		var b := world.link_dock(l, "to")
		if a != null and b != null:
			out["links"].append({"from": [l["from"][0], a.cell.x, a.cell.y], "to": [l["to"][0], b.cell.x, b.cell.y]})
	return out


## Replaces the test area with [param data]. Returns "" or an error text;
## on an error the world is left as it was.
static func apply(world: WorldSim, data: Dictionary) -> String:
	if int(data.get("schema_version", 0)) != SCHEMA:
		return "Spielstand hat ein unbekanntes Format"
	for e: Dictionary in data.get("plots", []):
		if not world.reg.plot_sizes.has(String(e.get("size_id", ""))):
			return "Spielstand: unbekannte Grundstücksgrösse"
	world.reset()
	world.freebuild = bool(data.get("freebuild", false))
	world.infinite_money = bool(data.get("infinite_money", false))
	world.unlock_all = bool(data.get("unlock_all", false))
	world.set_money(float(data.get("money", 0.0)))
	var first_err := ""
	for e: Dictionary in data.get("plots", []):
		var p := world.restore_plot(int(e["id"]), String(e["name"]), String(e["size_id"]), Vector2i(int(e["origin"][0]), int(e["origin"][1])))
		var err := Blueprint.build_into(p, e.get("layout", {}))
		if not err.is_empty() and first_err.is_empty():
			first_err = "%s: %s" % [p.name, err]
		var t := float(e.get("time", 0.0))
		for f: FactorySim in p.floors:
			f.time = t
		var states: Array = e.get("state", [])
		for i in mini(states.size(), p.floors.size()):
			_apply_state(p.floors[i], states[i])
		p.edit_mode = bool(e.get("edit_mode", true))
		p.current_floor = clampi(int(e.get("current_floor", 0)), 0, p.floors.size() - 1)
	world.set_next_plot_id(int(data.get("next_plot_id", world.plots.size() + 1)))
	for l: Dictionary in data.get("links", []):
		var a := world.plot_by_id(int(l["from"][0]))
		var b := world.plot_by_id(int(l["to"][0]))
		if a == null or b == null:
			continue
		var da := a.ground().dock_at(Vector2i(int(l["from"][1]), int(l["from"][2])))
		var db := b.ground().dock_at(Vector2i(int(l["to"][1]), int(l["to"][2])))
		if da != null and db != null:
			world.link_docks(a, da.id, b, db.id)
	world.plots_changed.emit()
	return first_err


## Writes the test area to [param path]. Returns "" or an error text.
static func save_to(world: WorldSim, path: String = DEFAULT_PATH) -> String:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return "Speichern fehlgeschlagen (%s)" % error_string(FileAccess.get_open_error())
	f.store_string(JSON.stringify(capture(world)))
	return ""


## Loads [param path] into the world. Returns "" or an error text.
static func load_from(world: WorldSim, path: String = DEFAULT_PATH) -> String:
	if not FileAccess.file_exists(path):
		return "Noch kein Spielstand gespeichert"
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		return "Spielstand ist beschädigt"
	return apply(world, data)


static func exists(path: String = DEFAULT_PATH) -> bool:
	return FileAccess.file_exists(path)


# --- contents of one floor ----------------------------------------------------

static func _item_out(it: Dictionary) -> Dictionary:
	return {"p": it["p"], "pos": float(it.get("pos", 0.0)), "n": float(it.get("n", 1)), "pal": bool(it.get("pal", false))}


static func _item_in(d: Dictionary) -> Dictionary:
	var n := float(d.get("n", 1))
	return {"p": String(d["p"]), "pos": float(d.get("pos", 0.0)), "n": int(n) if n == floorf(n) else n, "pal": bool(d.get("pal", false))}


static func _capture_state(sim: FactorySim) -> Dictionary:
	var st := {"belts": [], "machines": [], "converters": [], "racks": [], "nets": [], "docks": [], "forklifts": []}
	for b: SimBelt in sim.belts.values():
		if not b.items.is_empty():
			st["belts"].append({"x": b.cell.x, "y": b.cell.y, "items": _items_out(b.items)})
	for c: Vector2i in sim.crossings:
		for lane: SimBelt in sim.crossings[c]:
			if not lane.items.is_empty():
				st["belts"].append({"x": c.x, "y": c.y, "lane": lane.dir, "items": _items_out(lane.items)})
	for m: SimMachine in sim.machines.values():
		st["machines"].append({"x": m.origin.x, "y": m.origin.y, "in": m.in_buf.duplicate(), "out": m.out_buf.duplicate(), "progress": m.progress, "crafting": m.crafting})
	for cv: SimConverter in sim.converters.values():
		st["converters"].append({"x": cv.cell.x, "y": cv.cell.y, "product": cv.product, "amount": cv.amount, "target": cv.target, "pending": _items_out(cv.pending), "pack_timer": cv.pack_timer})
	for r: SimRack in sim.racks.values():
		if not r.items.is_empty():
			st["racks"].append({"x": r.origin.x, "y": r.origin.y, "items": _items_out(r.items)})
	for n: SimPipeNet in sim.nets:
		if not n.fluid.is_empty() and not n.cells.is_empty():
			st["nets"].append({"x": n.cells[0].x, "y": n.cells[0].y, "fluid": n.fluid, "content": n.content})
	for d: SimDock in sim.docks.values():
		if not d.fork_out.is_empty():
			st["docks"].append({"x": d.cell.x, "y": d.cell.y, "fork_out": _items_out(d.fork_out)})
	for f: SimForklift in sim.warehouse.forklifts:
		if not f.cargo.is_empty():
			st["forklifts"].append({"x": f.cell.x, "y": f.cell.y, "cargo": _item_out(f.cargo)})
	return st


static func _items_out(list: Array) -> Array:
	var out: Array = []
	for it: Dictionary in list:
		out.append(_item_out(it))
	return out


static func _items_in(list: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Dictionary in list:
		out.append(_item_in(d))
	return out


static func _apply_state(sim: FactorySim, st: Dictionary) -> void:
	for e: Dictionary in st.get("belts", []):
		var bc := Vector2i(int(e["x"]), int(e["y"]))
		var b: SimBelt = sim.belts.get(bc)
		if e.has("lane") and sim.crossings.has(bc):
			b = sim.crossings[bc][int(e["lane"]) % 4]
		if b != null:
			b.items = _items_in(e["items"])
	for e: Dictionary in st.get("machines", []):
		var m := sim.machine_at(Vector2i(int(e["x"]), int(e["y"])))
		if m == null:
			continue
		for k: String in e.get("in", {}):
			if m.in_buf.has(k):
				m.in_buf[k] = _num(e["in"][k], m.liquid.has(k))
		for k: String in e.get("out", {}):
			if m.out_buf.has(k):
				m.out_buf[k] = _num(e["out"][k], m.liquid.has(k))
		m.progress = float(e.get("progress", 0.0))
		m.crafting = bool(e.get("crafting", false))
	for e: Dictionary in st.get("converters", []):
		var occ: Dictionary = sim.occupancy.get(Vector2i(int(e["x"]), int(e["y"])), {})
		if occ.get("kind", "") != "converter":
			continue
		var cv: SimConverter = sim.converters[occ["id"]]
		cv.product = String(e.get("product", ""))
		cv.amount = float(e.get("amount", 0.0))
		cv.target = int(e.get("target", 0))
		cv.pending = _items_in(e.get("pending", []))
		cv.pack_timer = float(e.get("pack_timer", 0.0))
	for e: Dictionary in st.get("racks", []):
		var r := sim.rack_at(Vector2i(int(e["x"]), int(e["y"])))
		if r != null:
			r.items = _items_in(e["items"]).slice(0, r.slots)
	for e: Dictionary in st.get("nets", []):
		var n: SimPipeNet = sim.net_of.get(Vector2i(int(e["x"]), int(e["y"])))
		if n != null:
			n.fluid = String(e["fluid"])
			n.content = minf(float(e["content"]), n.capacity)
	for e: Dictionary in st.get("docks", []):
		var d := sim.dock_at(Vector2i(int(e["x"]), int(e["y"])))
		if d != null:
			d.fork_out = _items_in(e["fork_out"])
	for e: Dictionary in st.get("forklifts", []):
		var f := sim.warehouse.forklift_at(Vector2i(int(e["x"]), int(e["y"])))
		if f != null:
			f.cargo = _item_in(e["cargo"])


static func _num(v: Variant, liquid: bool) -> Variant:
	return float(v) if liquid else int(v)

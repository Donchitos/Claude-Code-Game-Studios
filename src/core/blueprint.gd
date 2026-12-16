class_name Blueprint
extends RefCounted
## A whole factory layout as plain data, so it can be stored as JSON and
## placed again as a new plot. Placed copies are independent: nothing links
## them back to the blueprint. Dock couplings are not part of a blueprint.
##
## Layout format:
## {"name", "size_id", "machines": [{"def","x","y","rot","tier"}],
##  "converters": [{"def","x","y"}], "docks": [{"def","x","y","product","pallets"}],
##  "belts": [{"x","y","dir"}], "pipes": [[x, y]], "racks": [{"def","x","y","rot"}],
##  "tracks": [[x, y]], "forklifts": [{"x","y","src","dst"}]}
## A forklift's "src"/"dst" is "racks", "" or the [x, y] cell of the station.


## Captures the layout of [param plot] under [param name].
static func capture(plot: FactoryPlot, name: String) -> Dictionary:
	var sim := plot.sim
	var out := {"name": name, "size_id": plot.size_id, "machines": [], "converters": [], "docks": [], "belts": [], "pipes": [], "racks": [], "tracks": [], "forklifts": []}
	for m: SimMachine in sim.machines.values():
		out["machines"].append({"def": m.def_id, "x": m.origin.x, "y": m.origin.y, "rot": m.rotation, "tier": m.tier})
	for cv: SimConverter in sim.converters.values():
		out["converters"].append({"def": cv.def_id, "x": cv.cell.x, "y": cv.cell.y})
	for d: SimDock in sim.docks.values():
		if d.is_spawnbox:
			continue
		out["docks"].append({"def": d.def_id, "x": d.cell.x, "y": d.cell.y, "product": d.product, "pallets": d.as_pallets})
	for b: SimBelt in sim.belts.values():
		out["belts"].append({"x": b.cell.x, "y": b.cell.y, "dir": b.dir})
	for c: Vector2i in sim.pipes:
		out["pipes"].append([c.x, c.y])
	for r: SimRack in sim.racks.values():
		out["racks"].append({"def": r.def_id, "x": r.origin.x, "y": r.origin.y, "rot": r.rotation})
	for c: Vector2i in sim.tracks:
		out["tracks"].append([c.x, c.y])
	for f: SimForklift in sim.warehouse.forklifts:
		out["forklifts"].append({"x": f.cell.x, "y": f.cell.y, "src": _setting_out(sim, f.src_key), "dst": _setting_out(sim, f.dst_key)})
	return out


## Total build price of a layout: every piece plus machine upgrades.
static func cost(reg: DataRegistry, layout: Dictionary) -> float:
	var total := 0.0
	for key: String in ["machines", "converters", "docks", "racks"]:
		for e: Dictionary in layout.get(key, []):
			total += float(reg.get_def(String(e["def"])).get("cost", 0.0))
	for m: Dictionary in layout.get("machines", []):
		for t in int(m.get("tier", 0)):
			total += maxf(reg.upgrade_cost(String(m["def"]), t), 0.0)
	total += float(reg.get_def("foerderband").get("cost", 0.0)) * layout.get("belts", []).size()
	total += float(reg.get_def("rohrleitung").get("cost", 0.0)) * layout.get("pipes", []).size()
	total += float(reg.get_def("staplerweg").get("cost", 0.0)) * layout.get("tracks", []).size()
	total += float(reg.get_def("stapler").get("cost", 0.0)) * layout.get("forklifts", []).size()
	return total


## Builds [param layout] into the empty [param sim]. Returns "" or the first
## piece that could not be placed.
static func build_into(sim: FactorySim, layout: Dictionary) -> String:
	var reg := sim.reg
	for key: String in ["machines", "converters", "docks", "racks"]:
		for e: Dictionary in layout.get(key, []):
			var def_id := String(e["def"])
			if reg.get_def(def_id).is_empty():
				return "Unbekannter Bautyp im Blueprint: %s" % def_id
			var c := Vector2i(int(e["x"]), int(e["y"]))
			var id := sim.place(def_id, c, int(e.get("rot", 0)))
			if id < 0:
				return "%s bei %s passt nicht" % [reg.display_name(def_id), c]
			if key == "machines":
				sim.set_machine_tier(id, int(e.get("tier", 0)))
			elif key == "docks" and sim.docks[id].is_input:
				if reg.products.has(String(e.get("product", ""))):
					sim.set_dock_product(id, String(e["product"]))
				sim.set_dock_pallets(id, bool(e.get("pallets", false)))
	for b: Dictionary in layout.get("belts", []):
		sim.place("foerderband", Vector2i(int(b["x"]), int(b["y"])), int(b["dir"]))
	for p: Array in layout.get("pipes", []):
		sim.place("rohrleitung", Vector2i(int(p[0]), int(p[1])), 0)
	for t: Array in layout.get("tracks", []):
		sim.place("staplerweg", Vector2i(int(t[0]), int(t[1])), 0)
	for f: Variant in layout.get("forklifts", []):
		var e: Dictionary = f if f is Dictionary else {"x": f[0], "y": f[1]}
		var c := Vector2i(int(e["x"]), int(e["y"]))
		if sim.place("stapler", c, 0) < 0:
			continue
		var fl := sim.warehouse.forklift_at(c)
		sim.warehouse.set_job(fl, _setting_in(sim, e.get("src", "")), _setting_in(sim, e.get("dst", "")))
	return ""


static func _setting_out(sim: FactorySim, key: String) -> Variant:
	if key.is_empty() or key == ForkliftSystem.RACKS:
		return key
	var c := sim.warehouse.cell_of(key)
	return [c.x, c.y]


static func _setting_in(sim: FactorySim, v: Variant) -> String:
	if v is Array and (v as Array).size() == 2:
		return sim.warehouse.key_at(Vector2i(int(v[0]), int(v[1])))
	return String(v) if v is String else ""

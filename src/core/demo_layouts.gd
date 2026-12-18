class_name DemoLayouts
extends RefCounted
## Ready-made layouts for quick testing (/demo). Coordinates are plot-local cells.

## Iron ore + coal -> Hochofen -> Stahlwerk -> Blechwalzwerk -> exit dock.
## Needs a plot of at least 20x10. Returns "" or an error text.
static func steel_chain(world: WorldSim, plot: FactoryPlot) -> String:
	var steps: Array = [
		["dock_eingang", Vector2i(0, 3), 0],
		["dock_eingang", Vector2i(0, 5), 0],
		["dock_eingang", Vector2i(0, 8), 0],
		["hochofen", Vector2i(4, 3), 0],
		["stahlwerk", Vector2i(9, 3), 0],
		["blechwalzwerk", Vector2i(15, 3), 0],
		["dock_ausgang", Vector2i(19, 3), 0],
	]
	var belt_runs: Array = [
		[Vector2i(1, 3), Vector2i(3, 3), 0],
		[Vector2i(1, 5), Vector2i(2, 5), 0],
		[Vector2i(3, 5), Vector2i(3, 5), 3],
		[Vector2i(3, 4), Vector2i(3, 4), 0],
		[Vector2i(6, 3), Vector2i(8, 3), 0],
		[Vector2i(1, 8), Vector2i(7, 8), 0],
		[Vector2i(8, 8), Vector2i(8, 5), 3],
		[Vector2i(8, 4), Vector2i(8, 4), 0],
		[Vector2i(12, 3), Vector2i(14, 3), 0],
		[Vector2i(18, 3), Vector2i(18, 3), 0],
	]
	plot.sim.clear()
	for s: Array in steps:
		var err := world.build(plot, s[0], s[1], s[2])
		if not err.is_empty():
			return "%s bei %s: %s" % [s[0], s[1], err]
	for r: Array in belt_runs:
		var a: Vector2i = r[0]
		var b: Vector2i = r[1]
		var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
		var c := a
		while true:
			var err := world.build(plot, "foerderband", c, r[2])
			if not err.is_empty():
				return "Band bei %s: %s" % [c, err]
			if c == b:
				break
			c += step
	var raws := ["eisenerz", "kohle", "kohle"]
	var i := 0
	for d: SimDock in plot.sim.docks.values():
		if d.is_input:
			plot.sim.set_dock_product(d.id, raws[i])
			i += 1
	return ""


## The steel chain inside a furnished hall: office corner (glass office,
## break room, lockers, waiting area, plants) and a yard strip with
## containers, water tower, silo, chimney, air conditioning and barriers
## (concept "Deko-Elemente"), plus a furnished office floor (OG 1) on top.
## Needs a plot of at least 20x20.
static func furnished_hall(world: WorldSim, plot: FactoryPlot) -> String:
	if plot.sim.size.x < 20 or plot.sim.size.y < 20:
		return "Braucht mindestens ein mittleres Grundstück."
	var err := steel_chain(world, plot)
	if not err.is_empty():
		return err
	return _build_all(world, plot, [
		["deko_buero_kabine", Vector2i(13, 13), 0], ["deko_buero_kabine", Vector2i(16, 13), 0],
		["deko_pausenraum", Vector2i(13, 16), 0], ["deko_spinde", Vector2i(16, 17), 0],
		["deko_spinde", Vector2i(17, 17), 0], ["deko_wartebereich", Vector2i(18, 16), 0],
		["deko_pflanze", Vector2i(15, 13), 0], ["deko_pflanze", Vector2i(15, 17), 0],
		["deko_container_stapel", Vector2i(2, 13), 0], ["deko_container_stapel", Vector2i(3, 13), 0],
		["deko_container_stapel", Vector2i(2, 16), 1], ["deko_wasserturm", Vector2i(6, 14), 0],
		["deko_silo", Vector2i(8, 14), 0], ["deko_silo", Vector2i(9, 14), 0],
		["deko_schornstein", Vector2i(6, 17), 0], ["deko_klimageraet", Vector2i(8, 17), 0],
		["deko_klimageraet", Vector2i(9, 17), 0], ["deko_warnbake", Vector2i(5, 11), 0],
		["deko_warnbake", Vector2i(6, 11), 0], ["deko_bodenpfeil", Vector2i(11, 11), 0],
		["deko_bodenpfeil", Vector2i(11, 12), 1],
	]) + _office_on_top(world, plot)


## Adds the furnished office floor (OG 1) and goes back to the ground floor.
static func _office_on_top(world: WorldSim, plot: FactoryPlot) -> String:
	var err := world.add_floor(plot, true)
	plot.current_floor = 0
	return err


## Every decor piece taken over from the building kit (baukasten/), packed
## row by row on an empty plot, to look at them in the game.
static func decor_kit(world: WorldSim, plot: FactoryPlot) -> String:
	plot.sim.clear()
	var reg: DataRegistry = world.reg
	var pos := Vector2i(1, 1)
	var row_h := 0
	for id: String in reg.logistics:
		if reg.logistics_kind(id) != "decor":
			continue
		var e: Dictionary = ModelCatalog.entry(id)
		if not String(e.get("file", "")).contains("/baukasten/"):
			continue
		var fp := reg.footprint(id, 0)
		if pos.x + fp.x > plot.sim.size.x - 1:
			pos = Vector2i(1, pos.y + row_h + 1)
			row_h = 0
		if pos.y + fp.y > plot.sim.size.y - 1:
			return "Grundstück zu klein für alle Teile."
		var err := world.build(plot, id, pos, 0)
		if not err.is_empty():
			return "%s: %s" % [id, err]
		pos.x += fp.x + 1
		row_h = maxi(row_h, fp.y)
	return ""


## PC final assembly fed by five entry docks (chips, RAM, power supply, PC
## case, circuit board) and one exit dock. Needs a plot of at least 20x20.
## The routes never cross: the farthest column takes the outermost row.
static func pc_assembly(world: WorldSim, plot: FactoryPlot) -> String:
	if plot.sim.size.x < 20 or plot.sim.size.y < 20:
		return "Braucht ein Grundstück ab 20×20 (Mittel oder Gross)."
	plot.sim.clear()
	var asm := Vector2i(9, 8)   # 5x3 assembly line: cells x 9..13, y 8..10
	var err := world.build(plot, "montageband_pc", asm, 0)
	if not err.is_empty():
		return "Montageband: " + err
	# [product, dock row, target column, true = from above]
	var plan: Array = [
		["computerchip", 1, 11, true],
		["ram_speicher", 3, 10, true],
		["netzteil", 5, 9, true],
		["gehaeuse_pc", 13, 9, false],
		["platine", 15, 10, false],
	]
	for f: Array in plan:
		var row: int = f[1]
		var col: int = f[2]
		var above: bool = f[3]
		err = world.build(plot, "dock_eingang", Vector2i(0, row), 0)
		if not err.is_empty():
			return "Dock: " + err
		plot.sim.set_dock_product(plot.sim.dock_at(Vector2i(0, row)).id, f[0])
		for x in range(1, col):
			err = world.build(plot, "foerderband", Vector2i(x, row), 0)
			if not err.is_empty():
				return "Band %s: %s" % [Vector2i(x, row), err]
		var dir := 1 if above else 3
		var stop_y := asm.y - 1 if above else asm.y + 3
		var y := row
		while true:
			err = world.build(plot, "foerderband", Vector2i(col, y), dir)
			if not err.is_empty():
				return "Band %s: %s" % [Vector2i(col, y), err]
			if y == stop_y:
				break
			y += 1 if above else -1
	for x in range(asm.x + 5, plot.sim.size.x - 1):
		world.build(plot, "foerderband", Vector2i(x, asm.y + 1), 0)
	err = world.build(plot, "dock_ausgang", Vector2i(plot.sim.size.x - 1, asm.y + 1), 0)
	return "Ausgangs-Dock: " + err if not err.is_empty() else ""


## Two coupled factories: the steel chain (without the sheet mill) ships
## steel from its exit dock straight to a small tube factory next door.
## Builds into [param plot] and adds a small plot. Returns "" or an error.
static func coupled_chain(world: WorldSim, plot: FactoryPlot) -> String:
	var err := steel_chain(world, plot)
	if not err.is_empty():
		return err
	var mill := plot.sim.machine_at(Vector2i(15, 3))
	if mill != null:
		world.demolish(plot, Vector2i(15, 3))
	for x in range(15, 18):
		err = world.build(plot, "foerderband", Vector2i(x, 3), 0)
		if not err.is_empty():
			return "Band %s: %s" % [Vector2i(x, 3), err]
	var tubes := world.add_plot("klein")
	var parts: Array = [
		["dock_eingang", Vector2i(0, 4), 0],
		["foerderband", Vector2i(1, 4), 0],
		["foerderband", Vector2i(2, 4), 0],
		["rohrwerk", Vector2i(3, 4), 0],
		["foerderband", Vector2i(5, 4), 0],
		["foerderband", Vector2i(6, 4), 0],
		["foerderband", Vector2i(7, 4), 0],
		["foerderband", Vector2i(8, 4), 0],
		["dock_ausgang", Vector2i(9, 4), 0],
	]
	for p: Array in parts:
		err = world.build(tubes, p[0], p[1], p[2])
		if not err.is_empty():
			return "%s bei %s: %s" % [p[0], p[1], err]
	return world.link_docks(plot, plot.sim.dock_at(Vector2i(19, 3)).id, tubes, tubes.sim.dock_at(Vector2i(0, 4)).id)


## Oil: two entry docks deliver crude-oil pallets, liquid unpackers feed two
## refineries through pipes. Plastic granulate leaves on a belt through a
## palletizer, fuel leaves through a pipe and a liquid palletizer. Both go
## out as pallets. Needs a plot of at least 20x12.
static func oil_refinery(world: WorldSim, plot: FactoryPlot) -> String:
	if plot.sim.size.x < 20 or plot.sim.size.y < 12:
		return "Braucht ein Grundstück ab 20×12 (Mittel oder Gross)."
	plot.sim.clear()
	var last := plot.sim.size.x - 1
	# [row, refinery, output path: "belt" (solid) or "pipe" (liquid)]
	var lines: Array = [[3, "raffinerie_kunststoff", "belt"], [8, "raffinerie_kraftstoff", "pipe"]]
	for ln: Array in lines:
		var y: int = ln[0]
		var parts: Array = [
			["dock_eingang", Vector2i(0, y), 0],
			["foerderband", Vector2i(1, y), 0],
			["foerderband", Vector2i(2, y), 0],
			["fluessig_entpacker", Vector2i(3, y), 0],
			["rohrleitung", Vector2i(4, y), 0],
			["rohrleitung", Vector2i(5, y), 0],
			["rohrleitung", Vector2i(6, y), 0],
			[ln[1], Vector2i(7, y), 0],
		]
		# refineries are 3x3 cells (x 7..9), so the output side starts at x 10
		if ln[2] == "belt":
			parts.append(["foerderband", Vector2i(10, y), 0])
			parts.append(["foerderband", Vector2i(11, y), 0])
			parts.append(["palettierer", Vector2i(12, y), 0])
		else:
			parts.append(["rohrleitung", Vector2i(10, y), 0])
			parts.append(["rohrleitung", Vector2i(11, y), 0])
			parts.append(["fluessig_palettierer", Vector2i(12, y), 0])
		for x in range(13, last):
			parts.append(["foerderband", Vector2i(x, y), 0])
		parts.append(["dock_ausgang", Vector2i(last, y), 0])
		for p: Array in parts:
			var err := world.build(plot, p[0], p[1], p[2])
			if not err.is_empty():
				return "%s bei %s: %s" % [p[0], p[1], err]
		plot.sim.set_dock_product(plot.sim.dock_at(Vector2i(0, y)).id, "rohoel")
	return ""


## Warehouse: three entry docks deliver pallets (no belts). Six forklifts
## are set to bring them from the docks into the racks, two to bring stored
## pallets to the exit dock. The exit
## dock loads fewer pallets than arrive, so the racks fill up over time.
## Needs a plot of at least 20x20.
static func warehouse(world: WorldSim, plot: FactoryPlot) -> String:
	if plot.sim.size.x < 20 or plot.sim.size.y < 20:
		return "Braucht ein Grundstück ab 20×20 (Mittel oder Gross)."
	plot.sim.clear()
	var tracks: Array[Vector2i] = []
	for y in range(2, 18):
		tracks.append(Vector2i(1, y))
		tracks.append(Vector2i(18, y))
	for x in range(2, 18):
		tracks.append(Vector2i(x, 2))
		tracks.append(Vector2i(x, 17))
	for x: int in [5, 9, 13]:
		for y in range(3, 17):
			tracks.append(Vector2i(x, y))
	for c in tracks:
		var err := world.build(plot, "staplerweg", c, 0)
		if not err.is_empty():
			return "Strecke %s: %s" % [c, err]
	for x: int in [4, 6, 8, 10, 12, 14]:
		for y: int in [4, 8, 12]:
			var err := world.build(plot, "palettenregal", Vector2i(x, y), 0)
			if not err.is_empty():
				return "Regal %s: %s" % [Vector2i(x, y), err]
	var goods := {5: "eisenerz", 10: "kohle", 15: "kupfererz"}
	for y: int in goods:
		var err := world.build(plot, "dock_eingang", Vector2i(0, y), 0)
		if not err.is_empty():
			return "Dock: " + err
		var d := plot.sim.dock_at(Vector2i(0, y))
		plot.sim.set_dock_product(d.id, goods[y])
		plot.sim.set_dock_pallets(d.id, true)
	var e2 := world.build(plot, "dock_ausgang", Vector2i(19, 9), 0)
	if not e2.is_empty():
		return "Ausgangs-Dock: " + e2
	# Every forklift gets its trip: two per entry dock into the racks, three
	# from the racks to the exit dock.
	var wh := plot.sim.warehouse
	var exit_key := wh.key_at(Vector2i(19, 9))
	var plan: Array = [
		[Vector2i(1, 3), Vector2i(0, 5), ""], [Vector2i(1, 8), Vector2i(0, 5), ""],
		[Vector2i(1, 13), Vector2i(0, 10), ""], [Vector2i(5, 3), Vector2i(0, 10), ""],
		[Vector2i(9, 3), Vector2i(0, 15), ""], [Vector2i(13, 3), Vector2i(0, 15), ""],
		[Vector2i(18, 3), null, exit_key], [Vector2i(18, 12), null, exit_key],
		[Vector2i(18, 16), null, exit_key],
	]
	for p: Array in plan:
		var err := world.build(plot, "stapler", p[0], 0)
		if not err.is_empty():
			return "Stapler %s: %s" % [p[0], err]
		var src := ForkliftSystem.RACKS if p[1] == null else wh.key_at(p[1])
		var dst := ForkliftSystem.RACKS if String(p[2]).is_empty() else String(p[2])
		err = wh.set_job(wh.forklift_at(p[0]), src, dst)
		if not err.is_empty():
			return "Stapler-Auftrag %s: %s" % [p[0], err]
	return ""


## Showroom: one machine per sector in stages I, II and III, so the build
## shapes can be compared. Needs a 30x30 plot.
static func showroom(world: WorldSim, plot: FactoryPlot) -> String:
	if plot.sim.size.x < 30:
		return "Braucht ein grosses Grundstück (/addplot gross)."
	plot.sim.clear()
	var reg := world.reg
	var by_sector := {}
	for id in reg.machine_order:
		var sec: String = reg.machines[id].get("sector", "")
		if by_sector.has(sec) or reg.machines[id].has("visual") or reg.needs_pipes(id):
			continue
		if reg.footprint(id, 0) != Vector2i(2, 2) and reg.footprint(id, 0) != Vector2i(3, 2):
			continue
		by_sector[sec] = id
	var y := 1
	for sec: String in by_sector:
		for t in 3:
			var o := Vector2i(2 + t * 5, y)
			if not world.build(plot, by_sector[sec], o, 0).is_empty():
				continue
			var m := plot.sim.machine_at(o)
			plot.sim.set_machine_tier(m.id, t)
		y += 3
	return ""


## Two floors: ore and coal go up by vertical belts to a blast furnace on
## OG 1; the iron comes back down by a third vertical belt and leaves
## through the exit dock on the ground floor. Needs a plot of at least 20x10.
static func two_floors(world: WorldSim, plot: FactoryPlot) -> String:
	if plot.ground().size.x < 20:
		return "Braucht ein Grundstück ab 20 Zellen Breite."
	for f: FactorySim in plot.floors:
		f.clear()
	plot.verticals.clear()
	if plot.floors.size() < 2:
		var e := world.add_floor(plot)
		if not e.is_empty():
			return "Stockwerk: " + e
	plot.current_floor = 0
	var ground: Array = [
		["dock_eingang", Vector2i(0, 3), 0], ["dock_eingang", Vector2i(0, 5), 0],
		["foerderband", Vector2i(1, 3), 0], ["foerderband", Vector2i(1, 5), 0],
		["vertikalband", Vector2i(2, 3), 0], ["vertikalband", Vector2i(2, 5), 0],
		["vertikalband", Vector2i(7, 3), 0],
		["dock_ausgang", Vector2i(19, 3), 0],
	]
	for x in range(8, 19):
		ground.append(["foerderband", Vector2i(x, 3), 0])
	var err := _build_all(world, plot, ground)
	if not err.is_empty():
		return "EG: " + err
	var down := plot.vertical_at(0, Vector2i(7, 3))
	plot.set_vertical_up(down, false)
	var raws := ["eisenerz", "kohle"]
	var i := 0
	for d: SimDock in plot.ground().docks.values():
		if d.is_input and not d.vertical:
			plot.ground().set_dock_product(d.id, raws[i])
			i += 1
	plot.current_floor = 1
	err = _build_all(world, plot, [
		["foerderband", Vector2i(3, 3), 0], ["foerderband", Vector2i(3, 5), 0],
		["foerderband", Vector2i(4, 5), 3], ["hochofen", Vector2i(4, 3), 0],
		["foerderband", Vector2i(6, 3), 0],
	])
	plot.current_floor = 0
	return "OG 1: " + err if not err.is_empty() else ""


static func _build_all(world: WorldSim, plot: FactoryPlot, steps: Array) -> String:
	for s: Array in steps:
		var err := world.build(plot, s[0], s[1], s[2])
		if not err.is_empty():
			return "%s bei %s: %s" % [s[0], s[1], err]
	return ""


## Train docks and belt crossings: ore arrives by train on the left edge,
## runs over four belts to a train exit dock on the right; a coal line from
## a truck dock at the top crosses all four belts and leaves at the bottom.
## Needs a plot of at least 20x20.
static func train_and_crossings(world: WorldSim, plot: FactoryPlot) -> String:
	plot.sim.clear()
	var last := plot.sim.size.x - 1
	for s: Array in [["dock_zug_eingang", Vector2i(0, 6), 1], ["dock_zug_ausgang", Vector2i(last, 6), 1],
			["dock_eingang", Vector2i(10, 0), 1], ["dock_ausgang", Vector2i(10, plot.sim.size.y - 1), 1]]:
		var err := world.build(plot, s[0], s[1], s[2])
		if not err.is_empty():
			return "%s: %s" % [world.reg.display_name(s[0]), err]
	for y in range(6, 10):
		for x in range(1, last):
			if x != 10:
				world.build(plot, "foerderband", Vector2i(x, y), 0)
		world.build(plot, "bandkreuzung", Vector2i(10, y), 0)
	for y in range(1, plot.sim.size.y - 1):
		if y < 6 or y > 9:
			world.build(plot, "foerderband", Vector2i(10, y), 1)
	plot.sim.set_dock_product(plot.sim.dock_at(Vector2i(0, 6)).id, "eisenerz")
	plot.sim.set_dock_product(plot.sim.dock_at(Vector2i(10, 0)).id, "kohle")
	return ""

extends TestBase
## Step 6e: train docks, a platform along the plot edge that loads and
## unloads several times faster than a truck dock.


func _world() -> WorldSim:
	var w := WorldSim.new(real_registry())
	w.freebuild = true
	return w


func _run(w: WorldSim, seconds: float) -> void:
	for i in int(seconds / 0.05):
		w.advance(0.05)


func test_train_dock_must_lie_along_the_edge() -> void:
	var w := _world()
	var p := w.add_plot("mittel")
	check(not w.build(p, "dock_zug_eingang", Vector2i(0, 5), 0).is_empty(), "Quer zum Rand geht nicht")
	check(w.build(p, "dock_zug_eingang", Vector2i(0, 5), 1).is_empty(), "Gedreht entlang dem linken Rand geht")
	check(w.build(p, "dock_zug_ausgang", Vector2i(5, 0), 0).is_empty(), "Entlang dem oberen Rand geht")
	var d := p.sim.dock_at(Vector2i(0, 8))
	check(d != null and d.cells.size() == 4, "Alle vier Zellen gehören zum Dock")
	check(p.sim.dock_at(Vector2i(0, 9)) == null, "Die fünfte nicht")
	w.demolish(p, Vector2i(0, 7))
	check(p.sim.dock_at(Vector2i(0, 5)) == null and not p.sim.occupancy.has(Vector2i(0, 6)), "Abreissen an einer Zelle entfernt den ganzen Bahnsteig")


## Train entry dock on the left edge, four belts across, train exit dock on
## the right edge.
func _platform(w: WorldSim, entry: String, exit: String) -> FactoryPlot:
	var p := w.add_plot("mittel")
	var last := p.sim.size.x - 1
	w.build(p, entry, Vector2i(0, 5), 1)
	for y in range(5, 9):
		for x in range(1, last):
			w.build(p, "foerderband", Vector2i(x, y), 0)
	w.build(p, exit, Vector2i(last, 5), 1)
	p.sim.set_dock_product(p.sim.dock_at(Vector2i(0, 5)).id, "eisenerz")
	p.edit_mode = false
	return p


func test_train_dock_moves_more_than_a_truck_dock() -> void:
	var w := _world()
	var p := _platform(w, "dock_zug_eingang", "dock_zug_ausgang")
	_run(w, 120.0)
	var rate := float(p.sim.delivered_per_minute().get("eisenerz", 0.0))
	var truck := float(w.reg.docks["dock_eingang"]["unload_per_minute"])
	check(rate > truck * 2.0, "Zug-Dock liefert über vier Bänder deutlich mehr als ein Lkw-Dock (%.0f/min gegen %.0f/min)" % [rate, truck])


func test_blueprint_keeps_the_platform_direction() -> void:
	var w := _world()
	var p := _platform(w, "dock_zug_eingang", "dock_zug_ausgang")
	var bp := Blueprint.capture(p, "bahn")
	var q := w.add_plot("mittel")
	check(Blueprint.build_into(q, bp["layout"] if bp.has("layout") else bp).is_empty(), "Blueprint passt")
	var d := q.sim.dock_at(Vector2i(0, 8))
	check(d != null and d.cells.size() == 4 and d.def_id == "dock_zug_eingang", "Bahnsteig ist wieder senkrecht am linken Rand")

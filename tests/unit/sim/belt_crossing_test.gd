extends TestBase
## Step 6e: belt crossings. Goods keep their direction; a crossing is a bit
## slower than a plain belt (concept: crossings lower real throughput).


func _world() -> WorldSim:
	var w := WorldSim.new(real_registry())
	w.freebuild = true
	return w


func _run(w: WorldSim, seconds: float) -> void:
	for i in int(seconds / 0.05):
		w.advance(0.05)


## Ore runs left to right along row 5, coal top to bottom along column 5;
## both end at exit docks. With [param cross] a crossing sits at (5, 5).
func _cross(w: WorldSim, cross: bool) -> FactoryPlot:
	var p := w.add_plot("klein")
	w.build(p, "dock_eingang", Vector2i(0, 5), 0)
	w.build(p, "dock_eingang", Vector2i(5, 0), 0)
	for x in range(1, 9):
		if x != 5:
			w.build(p, "foerderband", Vector2i(x, 5), 0)
	for y in range(1, 9):
		if y != 5:
			w.build(p, "foerderband", Vector2i(5, y), 1)
	if cross:
		check(w.build(p, "bandkreuzung", Vector2i(5, 5), 0).is_empty(), "Kreuzung gebaut")
	w.build(p, "dock_ausgang", Vector2i(9, 5), 0)
	w.build(p, "dock_ausgang", Vector2i(5, 9), 0)
	p.sim.set_dock_product(p.sim.dock_at(Vector2i(0, 5)).id, "eisenerz")
	p.sim.set_dock_product(p.sim.dock_at(Vector2i(5, 0)).id, "kohle")
	p.edit_mode = false
	return p


func test_goods_go_straight_through_both_ways() -> void:
	var w := _world()
	var p := _cross(w, true)
	_run(w, 90.0)
	check(p.sim.dock_at(Vector2i(9, 5)).delivered.get("eisenerz", 0) > 20, "Erz kommt rechts an")
	check(p.sim.dock_at(Vector2i(5, 9)).delivered.get("kohle", 0) > 20, "Kohle kommt unten an")
	check(not p.sim.dock_at(Vector2i(9, 5)).delivered.has("kohle"), "Keine Kohle rechts")
	check(not p.sim.dock_at(Vector2i(5, 9)).delivered.has("eisenerz"), "Kein Erz unten")


func test_crossing_costs_throughput_and_survives_blueprint_and_save() -> void:
	var w := _world()
	var p := _cross(w, true)
	_run(w, 120.0)
	var rate := float(p.sim.delivered_per_minute().get("eisenerz", 0.0))
	var belt := float(w.reg.bal("belt", "speed_cells_per_s", 0.5)) / float(w.reg.bal("belt", "item_spacing", 0.5)) * 60.0
	check(rate < belt * 0.9, "Kreuzung bremst (%.0f/min statt bis %.0f/min auf einem Band)" % [rate, belt])
	var bp := Blueprint.capture(p, "x")
	var q := w.add_plot("klein")
	check(Blueprint.build_into(q, bp).is_empty() and q.sim.crossings.has(Vector2i(5, 5)), "Blueprint nimmt die Kreuzung mit")
	var w2 := _world()
	check(SaveGame.apply(w2, SaveGame.capture(w)).is_empty(), "Spielstand lädt")
	var p2 := w2.plots[0]
	var n := 0
	for lane: SimBelt in p2.sim.crossings[Vector2i(5, 5)]:
		n += lane.items.size()
	var n0 := 0
	for lane: SimBelt in p.sim.crossings[Vector2i(5, 5)]:
		n0 += lane.items.size()
	check(n == n0, "Ware auf der Kreuzung bleibt erhalten (%d/%d)" % [n, n0])
	w.demolish(p, Vector2i(5, 5))
	check(not p.sim.crossings.has(Vector2i(5, 5)) and not p.sim.occupancy.has(Vector2i(5, 5)), "Abreissen entfernt die Kreuzung")
